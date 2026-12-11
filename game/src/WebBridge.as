package
{
   import flash.display.BitmapData;
   import flash.display.DisplayObject;
   import flash.display.Graphics;
   import flash.display.LoaderInfo;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.external.ExternalInterface;
   import flash.geom.Matrix;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import flash.net.LocalConnection;
   import flash.net.URLRequest;
   import flash.net.navigateToURL;
   import flash.system.ApplicationDomain;
   import flash.utils.ByteArray;
   import flash.utils.getDefinitionByName;

   /**
    * The game, as a service for a page beside it.
    *
    * The level editor that ships in the game is drawn in the game's own
    * language and lives on a 550x400 stage: it is quick to nudge a block and
    * slow to build a whole level in.  So the folder also carries `index.html`,
    * an editor that runs in the browser -- and this is what lets it work
    * without a second copy of the art or a second copy of the map format:
    *
    * - the page asks the game for its library, and the game hands back each
    *   symbol's picture and name as raw pixels (the page paints them on a
    *   canvas, so nothing has to be able to encode a PNG here);
    * - the page asks for the block catalogue (`EditorBlocks`), each block's
    *   size and its artwork, drawn with `ArtFactory`, the same pool the
    *   in-game editor places from;
    * - the page hands back a level as a list of blocks, and the game turns it
    *   into a map code with `EditorState` -- the format stays in one place --
    *   or starts it as a playtest by pressing the same buttons the in-game
    *   editor's PLAY does.
    *
    * None of this is on the path of the game: if the player runs the SWF on
    * its own, or in a host that has no bridge, `ExternalInterface` is not
    * there, `install` writes one line to Diag and stops.
    */
   public class WebBridge
   {
      private static var installed:Boolean = false;
      private static var library:Array = null;
      private static var catalogue:Array = null;

      /** The film's own parameters and URL, put here by `Preloader`. */
      public static var params:Object = null;
      public static var baseUrl:String = "";

      /** Called once, from `Preloader`, after the look and the store are up. */
      public static function install() : void
      {
         if(installed)
         {
            return;
         }
         installed = true;
         try
         {
            var want:String = params == null ? "" : String(params.remote == null ? "" : params.remote);
            remoteOff = want == "0" || want == "false";
            if(remoteOff)
            {
               Diag.note("bridge: no local game wanted");
            }
         }
         catch(paramError:Error)
         {
            remoteOff = false;
         }
         var there:Boolean = false;
         try
         {
            there = ExternalInterface.available;
         }
         catch(e:Error)
         {
            there = false;
         }
         if(!there)
         {
            // A projector, or a page that did not allow script access.  There
            // is no Other page to talk to, so this copy is the one a browser
            // can hand its levels to: it listens on a local connection and
            // starts what the web editor sends.
            Diag.note("bridge: no ExternalInterface");
            if(remoteOff)
            {
               // a page that says there is no local game means it: opening a
               // LocalConnection for nobody is a stub call and a warning
               Diag.note("bridge: not listening");
               return;
            }
            listen();
            return;
         }
         if(!asked())
         {
            // ExternalInterface says yes, but nothing asked for the bridge.
            // That matters: a player that reports itself available can still
            // have no page behind it -- a film hosted as a document of its
            // own, for one -- and there every addCallback throws a script
            // error in the host, ten dialogs the player has to dismiss for a
            // bridge nobody wanted.  A page opts in with flashvars="bridge=1".
            Diag.note("bridge: no page asked");
            if(remoteOff)
            {
               Diag.note("bridge: not listening");
               return;
            }
            listen();
            return;
         }
         try
         {
            ExternalInterface.addCallback("rbInfo",info);
            ExternalInterface.addCallback("rbAssets",assets);
            ExternalInterface.addCallback("rbAsset",asset);
            ExternalInterface.addCallback("rbBlocks",blocks);
            ExternalInterface.addCallback("rbBlockIcon",blockIcon);
            ExternalInterface.addCallback("rbBlockIcons",blockIcons);
            ExternalInterface.addCallback("rbAssetsRange",assetsRange);
            ExternalInterface.addCallback("rbCode",code);
            ExternalInterface.addCallback("rbParse",parse);
            ExternalInterface.addCallback("rbPlay",play);
            ExternalInterface.addCallback("rbReady",ready);
            ExternalInterface.addCallback("rbRemote",remote);
            ExternalInterface.addCallback("rbDiag",diagText);
            ExternalInterface.addCallback("rbWarmAll",warmAll);
            ExternalInterface.addCallback("rbCool",cool);
            ExternalInterface.addCallback("rbStopRun",stopWebRun);
            ExternalInterface.addCallback("rbHome",home);
            Diag.note("bridge: installed");
            // No call out to the page from here.  A page that answers while
            // this is still running calls straight back into a player that is
            // in the middle of starting up, and what that does is hang.  The
            // page asks (`rbInfo`) on a timer of its own instead.
         }
         catch(e:Error)
         {
            Diag.note("bridge: " + e.message);
            Diag.fail("bridge",e);
         }
      }

      /**
       * Open the web editor (index.html) at the player's request.
       *
       * In a page it is a tab of the same page, so the page is asked to switch
       * to it; on its own -- the projector, which is how the game is usually
       * played -- there is no page yet, and `navigateToURL` opens the default
       * browser on the file that sits beside the SWF.
       */
      public static function openSite() : void
      {
         try
         {
            // Only a page that asked for the bridge has rbOpenSite.  Calling
            // into one that does not is a script error the player has to
            // dismiss, which is worse than the fallback below.
            if(asked() && ExternalInterface.available)
            {
               var handled:* = ExternalInterface.call("rbOpenSite","index.html");
               if(handled == true)
               {
                  return;
               }
            }
         }
         catch(e:Error)
         {
         }
         try
         {
            var url:String = siteUrl();
            Diag.note("bridge: opening " + url);
            navigateToURL(new URLRequest(url),"_blank");
         }
         catch(inner:Error)
         {
            Diag.note("bridge: could not open a browser");
         }
      }

      // ---- the game the page is handed to ------------------------------------

      /**
       * One page, one running game.
       *
       * The editor lives in the browser and the game lives in its own window,
       * so the two have to be introduced.  Flash Player cannot listen on a
       * socket, but two copies of the same player on one machine can talk over
       * `LocalConnection`, and that is what this is: a copy running on its own
       * (no `ExternalInterface`, which is exactly the projector) waits under a
       * name; a copy inside the page -- which has that name cached -- asks
       * whether anybody is there and, if so, sends the level to it instead of
       * playing it in its little box in the corner.
       */
      /** Did the page ask for the bridge?  `flashvars="bridge=1"`. */
      private static function asked() : Boolean
      {
         try
         {
            if(params == null)
            {
               return false;
            }
            var v:Object = params.bridge;
            if(v == null)
            {
               return false;
            }
            var t:String = String(v);
            return t != "" && t != "0" && t.toLowerCase() != "false";
         }
         catch(e:Error)
         {
            return false;
         }
      }

      /** index.html, as a URL, worked out from where this film was loaded. */
      public static function siteUrl() : String
      {
         var base:String = baseUrl;
         if(base == null || base.length == 0)
         {
            return "index.html";
         }
         var cut:int = base.lastIndexOf("/");
         if(cut < 0)
         {
            return "index.html";
         }
         return base.substring(0,cut + 1) + "index.html";
      }

      private static const LOCAL_NAME:String = "redball_web_editor";

      private static var listener:LocalConnection = null;
      private static var sender:LocalConnection = null;
      private static var senderName:String = "";
      private static var heard:Boolean = false;
      /**
       * `remote=0`: there is no game on this machine to hand a level to.
       *
       * A page sets it.  `LocalConnection` is a player-to-player call: in a
       * browser it is a socket that no page is on the other end of, and asking
       * it -- which `rbRemote` does -- costs a synchronous wait.  Under Ruffle
       * that wait outlasts the player's script watchdog, the frame script is
       * terminated and the film is dead before it has drawn anything, which is
       * a black box and a console line about AVM2.  Nothing on a page needs it:
       * the playtest happens in the copy in the page.
       */
      private static var remoteOff:Boolean = false;

      /** Standalone: wait for a page to hand a level over. */
      private static function listen() : void
      {
         try
         {
            listener = new LocalConnection();
            listener.allowDomain("*");
            listener.client = {
               "ping":function(param1:String):void
               {
                  try
                  {
                     listener.send(String(param1),"pong");
                  }
                  catch(e:Error)
                  {
                  }
               },
               "play":function(param1:String, param2:String):void
               {
                  Diag.note("bridge: level arrived from the web editor");
                  remotePlay(param1,param2);
               }
            };
            listener.connect(LOCAL_NAME);
            Diag.note("bridge: listening for the web editor");
         }
         catch(e:Error)
         {
            Diag.note("bridge: cannot listen (" + e.message + ")");
            listener = null;
         }
      }

      /** In a page: the connection that asks the running game if it is there. */
      private static function link() : LocalConnection
      {
         if(sender == null)
         {
            try
            {
               sender = new LocalConnection();
               senderName = "redball_web_page_" + Math.floor(Math.random() * 100000000);
               sender.client = {
                  "pong":function():void
                  {
                     heard = true;
                  }
               };
               sender.connect(senderName);
            }
            catch(e:Error)
            {
               Diag.note("bridge: cannot open a local connection (" + e.message + ")");
            }
         }
         return sender;
      }

      /** Ask once whether a game is running beside this page. */
      private static function ping() : void
      {
         if(remoteOff)
         {
            heard = false;
            return;
         }
         heard = false;
         try
         {
            link().send(LOCAL_NAME,"ping",senderName);
         }
         catch(e:Error)
         {
         }
      }

      /** Whether the page has a running game to hand levels to. */
      private static function remote() : String
      {
         ping();
         return Json.stringify({"ok":true,"remote":heard});
      }

      /** A level arriving over the local connection, played in this copy. */
      private static function remotePlay(param1:String, param2:String) : void
      {
         try
         {
            var why:String = apply(param1);
            if(why != null)
            {
               Diag.note("bridge: bad level from the page -- " + why);
               return;
            }
            if(!EditorState.startSet)
            {
               EditorState.suggestStart();
            }
            Published.playingId = "";
            Published.playingName = param2 == null ? "FROM THE WEB EDITOR" : String(param2);
            Published.playingMaker = Profile.getName();
            Published.playingLocalId = "";
            Preloader.startLevelNum = EditorState.LEVEL_ID;
            var root:DisplayObject = Preloader.stageLink.getChildAt(0);
            var pre:Preloader = root as Preloader;
            if(pre == null)
            {
               return;
            }
            var i:int = pre.numChildren - 1;
            while(i >= 0)
            {
               if(pre.getChildAt(i) is CodeScreen)
               {
                  pre.removeChildAt(i);
               }
               i--;
            }
            pre.gotoAndStop("game");
         }
         catch(e:Error)
         {
            Diag.fail("bridge/remote",e);
         }
      }

      /** Whether a page can talk to this copy of the game at all. */
      /** Ask the page to close the playtest: the menu's only button on the web. */
      /** The page has ended the run: nothing more is scored, nothing is sent. */
      private static function stopWebRun() : String
      {
         webRun = false;
         return Json.stringify({"ok":true});
      }

      /**
       * The page has closed the playtest: the film goes back to its menu and
       * stays loaded.
       *
       * The page used to throw the whole player away and mount a new one for
       * the next run.  A player is a wasm instance and a whole film: mounting
       * one per run is a download, a parse and a new world every time, and the
       * memory it leaves behind is never given back, which is a session that
       * gets slower the longer it is played.  The film can put itself back to
       * the menu it started on instead, and the next playtest starts in the
       * player that is already there.
       */
      private static function home() : String
      {
         webRun = false;
         try
         {
            var root:DisplayObject = Preloader.stageLink.getChildAt(0);
            var pre:Preloader = root as Preloader;
            if(pre != null)
            {
               pre.webHome();
            }
         }
         catch(e:Error)
         {
            Diag.fail("bridge/home",e);
            return Json.stringify({"ok":false,"error":String(e.message)});
         }
         return Json.stringify({"ok":true});
      }

      public static function leave() : void
      {
         try
         {
            ExternalInterface.call("rbLeave");
         }
         catch(e:Error)
         {
            Diag.fail("bridge/leave",e);
         }
      }

      public static function on() : Boolean
      {
         return installed;
      }

      // ---- what the page asks ------------------------------------------------

      private static function ready() : String
      {
         return info();
      }

      /**
       * Stand up one level at a time for every level the block catalogue uses.
       *
       * The page asks for this once before it reads the palette: a player that
       * builds a symbol's timeline over a frame has no art to give in the tick
       * the level is made, and this is what gives it the frames.
       */
      private static function warmAll() : String
      {
         var seen:Object = {};
         var i:int = 0;
         var left:int = 0;
         var stood:int = 0;
         while(i < EditorBlocks.ALL.length)
         {
            var l:int = int(EditorBlocks.ALL[i].l);
            if(seen[l] == null)
            {
               seen[l] = true;
               left++;
               // four at a time: seventeen levels of physics built in one tick
               // is a stall the page feels, and they only need to exist
               if(!ArtFactory.standing(l) && stood < 4)
               {
                  ArtFactory.stand(l);
                  stood++;
               }
            }
            i++;
         }
         return Json.stringify({"ok":true,"left":left,"stood":stood});
      }

      /** The reading is done: put down every level that was stood up for it. */
      private static function cool() : String
      {
         ArtFactory.clearStaged();
         Diag.note("art: levels put down");
         return Json.stringify({"ok":true});
      }

      /** The film's own report: what ran, and the first thing that failed. */
      private static function diagText() : String
      {
         return Json.stringify({"ok":true,"report":"art pools: " + ArtFactory.status() + "\n" + Diag.report()});
      }

      /** One small object saying what this game is and how much it has. */
      private static function info() : String
      {
         var out:Object = {
            "ok":true,
            "name":"Red Ball - Tournament Edition",
            "version":"1.7.2",
            "stage":{"w":550,"h":400},
            "assets":names().length,
            "blocks":catalogueOf().length
         };
         return Json.stringify(out);
      }

      /** Every symbol in the library, by name, that draws something. */
      private static function assets() : String
      {
         var list:Array = names();
         var out:Array = [];
         var i:int = 0;
         while(i < list.length)
         {
            if(artOf(String(list[i])) != null)
            {
               out.push(String(list[i]));
            }
            i++;
         }
         return Json.stringify(out);
      }

      /**
       * One symbol as raw pixels: `{ name, w, h, data }`, the data base64 of
       * the ARGB bytes `BitmapData.getPixels` hands over, so the page can put
       * them straight into a canvas.
       */
      private static function asset(param1:Number) : String
      {
         var i:int = int(param1);
         var list:Array = names();
         if(i < 0 || i >= list.length)
         {
            return fail("no such asset");
         }
         var bmp:BitmapData = artOf(String(list[i]));
         var at:Rectangle = origins[String(list[i])] as Rectangle;
         return picture(String(list[i]),bmp,at == null ? 0 : at.x - 1,at == null ? 0 : at.y - 1,128);
      }

      /**
       * A run of block pictures in one answer.
       *
       * Each picture costs a render and a base64 of the result; a palette is
       * thirty of them, and thirty crossings of the Ruffle boundary is what
       * made a first visit feel slow.  This hands the same objects back as one
       * array, so the page pays one crossing for a screenful.
       */
      private static function blockIcons(param1:Number, param2:Number) : String
      {
         var from:int = int(param1);
         var count:int = int(param2);
         if(from < 0 || count < 1 || count > 64)
         {
            return fail("bad range");
         }
         var parts:Array = [];
         var i:int = from;
         while(i < from + count && i < EditorBlocks.ALL.length)
         {
            parts.push(blockIcon(i));
            i++;
         }
         return "{\"ok\":true,\"from\":" + from + ",\"items\":[" + parts.join(",") + "]}";
      }

      /** The same trick for the picture gallery: a run of symbols, one cross. */
      private static function assetsRange(param1:Number, param2:Number) : String
      {
         var from:int = int(param1);
         var count:int = int(param2);
         var list:Array = names();
         if(from < 0 || count < 1 || count > 32)
         {
            return fail("bad range");
         }
         var parts:Array = [];
         var i:int = from;
         while(i < from + count && i < list.length)
         {
            parts.push(asset(i));
            i++;
         }
         return "{\"ok\":true,\"from\":" + from + ",\"items\":[" + parts.join(",") + "]}";
      }

      /** The blocks the editor can place, with their names and their sizes. */
      private static function blocks() : String
      {
         return Json.stringify(catalogueOf());
      }

      /** One block's own artwork, drawn the way the in-game editor draws it. */
      private static function blockIcon(param1:Number, param2:Number = 64) : String
      {
         var k:int = int(param1);
         if(k < 0 || k >= EditorBlocks.ALL.length)
         {
            return fail("no such block");
         }
         var bmp:BitmapData = null;
         var originX:Number = 0;
         var originY:Number = 0;
         var def:Object = EditorBlocks.ALL[k];
         var clip:MovieClip = null;
         try
         {
            clip = ArtFactory.take(int(def.l),String(def.n));
            if(clip != null)
            {
               var b:Rectangle = clip.getBounds(clip);
               if(b != null && b.width >= 1 && b.height >= 1)
               {
                  originX = b.x - 1;
                  originY = b.y - 1;
                  bmp = new BitmapData(Math.ceil(b.width) + 2,Math.ceil(b.height) + 2,true,0);
                  var m:Matrix = new Matrix();
                  m.translate(-b.x + 1,-b.y + 1);
                  bmp.draw(clip,m);
               }
            }
         }
         catch(e:Error)
         {
         }
         finally
         {
            if(clip != null)
            {
               try
               {
                  ArtFactory.put(int(def.l),String(def.n),clip);
               }
               catch(inner:Error)
               {
               }
            }
         }
         if(bmp == null)
         {
            // Nothing came off a level: fall back to the block's own symbol,
            // which is drawn straight from the library and does not need a
            // stage, a level or a frame to exist.  It is the same art at the
            // size it was drawn at.
            var direct:BitmapData = artOf(String(def.n));
            if(direct == null)
            {
               return fail("that block has no picture yet");
            }
            bmp = direct;
            originX = 0;
            originY = 0;
         }
         // A block's picture is the bounds of its clip, not the pixels that
         // are actually drawn: a sparse block hands back a big empty box, and
         // the page then draws -- and picks -- a rectangle much larger than
         // the thing on screen.  Cropping to the pixels that are there fixes
         // both the picture and the hitbox.
         var vis:Rectangle = null;
         try
         {
            vis = bmp.getColorBoundsRect(4278190080,0,false);
         }
         catch(v:Error)
         {
            vis = null;
         }
         if(vis != null && vis.width >= 1 && vis.height >= 1 &&
            (vis.width != bmp.width || vis.height != bmp.height))
         {
            var cropped:BitmapData = new BitmapData(vis.width,vis.height,true,0);
            cropped.copyPixels(bmp,vis,new Point(0,0));
            originX += vis.x;
            originY += vis.y;
            bmp = cropped;
         }
         var shape:Object = {
            "aw":bmp.width,
            "ah":bmp.height,
            "ox":originX,
            "oy":originY
         };
         // a size of 0 means the picture at its own size: the page asks for
         // that when it is drawing a block on the board, and for a thumbnail
         // when it is drawing a palette row
         var cap:int = int(param2);
         if(cap < 0)
         {
            cap = 0;
         }
         if(cap > 1024)
         {
            cap = 1024;
         }
         return picture(String(def.n),bmp,originX,originY,cap,shape);
      }

      /** A level from the page, as the game's own map code. */
      private static function code(param1:String) : String
      {
         var was:Object = EditorState.snapshot();
         try
         {
            var why:String = apply(param1);
            if(why != null)
            {
               return fail(why);
            }
            var made:String = EditorState.toCode();
            return Json.stringify({"ok":true,"code":made});
         }
         catch(e:Error)
         {
            return fail("could not build the level: " + e.message);
         }
         finally
         {
            EditorState.restore(was);
         }
      }

      /** A map code from the page, as blocks it can draw. */
      private static function parse(param1:String) : String
      {
         var was:Object = EditorState.snapshot();
         try
         {
            var why:String = EditorState.fromCode(param1);
            if(why != null)
            {
               return fail(why);
            }
            return Json.stringify({"ok":true,"level":levelOf()});
         }
         catch(e:Error)
         {
            return fail("could not read the code: " + e.message);
         }
         finally
         {
            EditorState.restore(was);
         }
      }

      /**
       * Start the level the page just built, the way the in-game editor's PLAY
       * does -- the level is handed to `EditorState` and the game jumps to its
       * own level frame, so what is played is a playtest and not a saved level.
       */
      private static function play(param1:String, param2:String) : String
      {
         try
         {
            // a game is open beside the page: the level belongs there, in the
            // window the player is actually looking at
            ping();
            if(heard)
            {
               try
               {
                  link().send(LOCAL_NAME,"play",param1,param2 == null ? "FROM THE WEB EDITOR" : String(param2));
                  return Json.stringify({"ok":true,"remote":true});
               }
               catch(sendError:Error)
               {
                  Diag.note("bridge: sending to the game failed (" + sendError.message + ")");
               }
            }
            var why:String = apply(param1);
            if(why != null)
            {
               return fail(why);
            }
            if(EditorState.layout.length == 0)
            {
               return fail("the level is empty");
            }
            if(!EditorState.startSet)
            {
               EditorState.suggestStart();
            }
            Published.playingId = "";
            Published.playingName = param2 == null ? "FROM THE WEB EDITOR" : String(param2);
            Published.playingMaker = Profile.getName();
            Published.playingLocalId = "";
            Preloader.startLevelNum = EditorState.LEVEL_ID;
            var root:DisplayObject = Preloader.stageLink.getChildAt(0);
            var pre:Preloader = root as Preloader;
            if(pre == null)
            {
               return fail("the game is not in a state to start a level");
            }
            // a screen the player left open would sit over the level: the
            // in-game editor takes itself off before its own playtest, so the
            // web one does the same for it
            var k:int = pre.numChildren - 1;
            while(k >= 0)
            {
               if(pre.getChildAt(k) is CodeScreen)
               {
                  pre.removeChildAt(k);
               }
               k--;
            }
            // a run that is already on the stage would keep its own physics:
            // take it off, then jump, so the frame builds the level again
            var old:int = pre.numChildren - 1;
            while(old >= 0)
            {
               var kid:DisplayObject = pre.getChildAt(old);
               // only the class that is compiled in: `Level` is the game's
               // own and referring to it here is what threw #1065 and made
               // every playtest answer "could not start it"
               if(kid is CustomLevel)
               {
                  pre.removeChildAt(old);
               }
               old--;
            }
            webRun = true;
            pre.markWebRun();
            pre.gotoAndStop("game");
            try
            {
               // let the page bring its own window forward, and take the
               // keyboard, so the run starts on a key press as usual
               ExternalInterface.call("rbFocusStage");
            }
            catch(e2:Error)
            {
            }
            return Json.stringify({"ok":true,"code":EditorState.toCode()});
         }
         catch(e:Error)
         {
            Diag.fail("bridge/play",e);
            return fail("could not start it: " + e.message);
         }
      }

      // ---- the level in the page's hands -------------------------------------

      /** Put the page's level into `EditorState`; null when it went in. */
      private static function apply(param1:String) : String
      {
         var data:* = null;
         try
         {
            data = Json.parse(param1);
         }
         catch(e:Error)
         {
            return "the level did not arrive in one piece";
         }
         if(data == null || data.layout == null)
         {
            return "the level has no blocks in it";
         }
         var layout:Array = [];
         var list:Array = data.layout as Array;
         var i:int = 0;
         while(i < list.length)
         {
            var it:Object = list[i];
            if(it != null)
            {
               var k:int = int(it.k);
               if(k >= 0 && k < EditorBlocks.ALL.length)
               {
                  var entry:Object = {
                     "k":k,
                     "x":Math.round(Number(it.x)),
                     "y":Math.round(Number(it.y)),
                     "rot":Math.round(Number(it.rot == null ? 0 : it.rot) / 15) * 15
                  };
                  // what the block does, when the page has said: kills, is
                  // bolted down, slides along a track and how far
                  if(it.s != null)
                  {
                     var set:Object = {};
                     var any:Boolean = false;
                     var names:Array = ["k","a","m","v","r"];
                     var j:int = 0;
                     while(j < names.length)
                     {
                        var key:String = String(names[j]);
                        if(it.s[key] != null)
                        {
                           set[key] = Math.round(Number(it.s[key]));
                           any = true;
                        }
                        j++;
                     }
                     if(any)
                     {
                        entry.s = set;
                     }
                  }
                  layout.push(entry);
               }
            }
            i++;
         }
         EditorState.layout = layout;
         if(data.start != null)
         {
            EditorState.startX = Math.round(Number(data.start.x));
            EditorState.startY = Math.round(Number(data.start.y));
            EditorState.startSet = true;
         }
         else
         {
            EditorState.startSet = false;
         }
         if(data.goal != null)
         {
            EditorState.goalX = Math.round(Number(data.goal.x));
            EditorState.goalY = Math.round(Number(data.goal.y));
         }
         return null;
      }

      /** The level in `EditorState`, the way the page draws one. */
      private static function levelOf() : Object
      {
         var layout:Array = [];
         var i:int = 0;
         while(i < EditorState.layout.length)
         {
            var it:Object = EditorState.layout[i];
            var part:Object = PartSettings.of(it,EditorBlocks.ALL[int(it.k)]);
            var rec:Object = {
               "k":int(it.k),
               "x":Number(it.x),
               "y":Number(it.y),
               "rot":Number(it.rot),
               "bits":PartSettings.toBits(part),
               "dist":PartSettings.toDist(part)
            };
            layout.push(rec);
            i++;
         }
         return {
            "layout":layout,
            "start":EditorState.startSet ? {"x":EditorState.startX,"y":EditorState.startY} : null,
            "goal":{"x":EditorState.goalX,"y":EditorState.goalY},
            "code":EditorState.toCode()
         };
      }

      // ---- the library -------------------------------------------------------

      /** Every exported symbol name, asked once and kept. */
      private static function names() : Array
      {
         if(library != null)
         {
            return library;
         }
         var out:Array = [];
         try
         {
            var root:DisplayObject = Preloader.stageLink.getChildAt(0);
            var info:LoaderInfo = root == null ? null : root.loaderInfo;
            var domain:ApplicationDomain = info == null ? null : info.applicationDomain;
            if(domain != null)
            {
               var list:* = domain.getQualifiedDefinitionNames();
               var i:int = 0;
               while(i < list.length)
               {
                  out.push(String(list[i]));
                  i++;
               }
            }
         }
         catch(e:Error)
         {
            Diag.note("bridge: no library list (" + e.message + ")");
         }
         out.sort();
         library = out;
         return out;
      }

      private static var art:Object = {};

      /** A run started from the page: its score is the page's business. */
      public static var webRun:Boolean = false;

      /** A symbol drawn once into pixels, or null when it is not a picture. */
      private static var origins:Object = {};

      private static function artOf(param1:String) : BitmapData
      {
         var key:String = param1;
         if(art.hasOwnProperty(key))
         {
            return art[key] as BitmapData;
         }
         var bmp:BitmapData = null;
         try
         {
            var cls:Class = getDefinitionByName(param1) as Class;
            if(cls != null)
            {
               var obj:Object = new cls();
               if(obj is BitmapData)
               {
                  var src:BitmapData = obj as BitmapData;
                  bmp = src.clone();
               }
               else if(obj is MovieClip)
               {
                  var mc:MovieClip = obj as MovieClip;
                  try
                  {
                     mc.gotoAndStop(1);
                  }
                  catch(inner:Error)
                  {
                  }
                  var b:Rectangle = mc.getBounds(mc);
                  if(b != null && b.width >= 1 && b.height >= 1)
                  {
                     origins[key] = b;
                     bmp = new BitmapData(Math.ceil(b.width) + 2,Math.ceil(b.height) + 2,true,0);
                     var m:Matrix = new Matrix();
                     m.translate(-b.x + 1,-b.y + 1);
                     bmp.draw(mc,m);
                  }
               }
            }
         }
         catch(e:Error)
         {
            bmp = null;
         }
         art[key] = bmp;
         return bmp;
      }

      /** The block list, in the order the game keeps it. */
      private static function catalogueOf() : Array
      {
         if(catalogue != null)
         {
            return catalogue;
         }
         var out:Array = [];
         var i:int = 0;
         while(i < EditorBlocks.ALL.length)
         {
            var def:Object = EditorBlocks.ALL[i];
            var size:Object = sizeOf(def);
            var dflt:Object = PartSettings.defaults(String(def.n),Number(def.d));
            out.push({
               "dflt":{"k":int(dflt.k),"a":int(dflt.a),"m":int(dflt.m),"v":int(dflt.v)},
               "d":Number(def.d),
               "k":i,
               "name":String(def.n),
               "kind":String(def.t),
               "level":int(def.l),
               "w":Number(size.w),
               "h":Number(size.h)
            });
            i++;
         }
         catalogue = out;
         return out;
      }

      /** How much room a block takes, from its own shape. */
      private static function sizeOf(param1:Object) : Object
      {
         var wide:Number = 0;
         var tall:Number = 0;
         var v:* = param1.v;
         if(v == null)
         {
            return {"w":0,"h":0};
         }
         if(String(param1.t) == "Circle")
         {
            var r:Number = Number(v[0]);
            return {"w":r * 2,"h":r * 2};
         }
         var i:int = 0;
         while(i < v.length)
         {
            var poly:Array = v[i] as Array;
            if(poly != null)
            {
               var j:int = 0;
               while(j < poly.length)
               {
                  var pt:Array = poly[j] as Array;
                  if(pt != null && pt.length >= 2)
                  {
                     wide = Math.max(wide,Math.abs(Number(pt[0])));
                     tall = Math.max(tall,Math.abs(Number(pt[1])));
                  }
                  j++;
               }
            }
            i++;
         }
         return {"w":wide * 2,"h":tall * 2};
      }

      // ---- talk ---------------------------------------------------------------

      /** `{ ok, name, w, h, data }`, or a failure the page can show. */
      private static function picture(param1:String, param2:BitmapData, param3:Number = 0, param4:Number = 0, param5:Number = 96, param6:Object = null) : String
      {
         if(param2 == null)
         {
            return fail("no picture for " + param1);
         }
         // a picture goes to the page as raw pixels, four bytes each, base64
         // on top: a block drawn at its full size is a quarter of a megabyte,
         // and a palette of them is tens of megabytes of text.  Draw it small
         // here, once, where it is a matrix multiply.
         if(param5 > 0 && (param2.width > param5 || param2.height > param5))
         {
            var fit:Number = Math.min(param5 / param2.width,param5 / param2.height);
            var small:BitmapData = new BitmapData(Math.max(1,Math.round(param2.width * fit)),Math.max(1,Math.round(param2.height * fit)),true,0);
            var zoom:Matrix = new Matrix();
            zoom.scale(fit,fit);
            small.draw(param2,zoom,null,null,null,true);
            param3 *= fit;
            param4 *= fit;
            param2 = small;
         }
         var bytes:ByteArray = null;
         try
         {
            bytes = param2.getPixels(param2.rect);
         }
         catch(e:Error)
         {
            return fail("could not read the pixels");
         }
         var out:Object = {
            "ok":true,
            "name":param1,
            "w":param2.width,
            "h":param2.height,
            // where the symbol's own origin sits inside the picture, so the
            // page can put the picture where the game would put the block
            "bx":param3,
            "by":param4,
            "data":b64(bytes)
         };
         if(param6 != null)
         {
            for(var key:String in param6)
            {
               out[key] = param6[key];
            }
         }
         return Json.stringify(out);
      }

      private static function fail(param1:String) : String
      {
         return Json.stringify({"ok":false,"error":param1});
      }

      /** Base64 of a byte array, by hand: the player has no encoder of its own. */
      private static function b64(param1:ByteArray) : String
      {
         var table:String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
         var out:String = "";
         var i:int = 0;
         var n:int = param1.length;
         var raw:ByteArray = param1;
         while(i + 2 < n)
         {
            var a:int = raw[i] & 255;
            var b:int = raw[i + 1] & 255;
            var c:int = raw[i + 2] & 255;
            out += table.charAt(a >> 2);
            out += table.charAt((a & 3) << 4 | b >> 4);
            out += table.charAt((b & 15) << 2 | c >> 6);
            out += table.charAt(c & 63);
            i += 3;
         }
         if(n - i == 1)
         {
            var a2:int = raw[i] & 255;
            out += table.charAt(a2 >> 2);
            out += table.charAt((a2 & 3) << 4);
            out += "==";
         }
         else if(n - i == 2)
         {
            var b2:int = raw[i] & 255;
            var c2:int = raw[i + 1] & 255;
            out += table.charAt(b2 >> 2);
            out += table.charAt((b2 & 3) << 4 | c2 >> 4);
            out += table.charAt((c2 & 15) << 2);
            out += "=";
         }
         return out;
      }
   }
}
