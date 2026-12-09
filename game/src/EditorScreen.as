package
{
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.display.MovieClip;
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.IOErrorEvent;
   import flash.events.KeyboardEvent;
   import flash.events.MouseEvent;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import flash.display.Stage;
   import flash.media.SoundMixer;
   import flash.media.SoundTransform;
   import flash.net.FileFilter;
   import flash.net.FileReference;
   import flash.system.System;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.text.TextFormat;
   import flash.ui.Keyboard;
   import flash.utils.ByteArray;

   /**
    * The level editor: a palette of the game's own blocks down the left, the
    * level being built on the right, and the whole screen to itself.
    *
    * The palette is every distinct clip the seventeen levels place, filtered by
    * what the block does, with the block's own art for a picture and one line
    * saying what it is.  Entry 0 is where the ball starts, 1 the exit.
    *
    * Place with a click, drag to line it up, R turns it, D copies it, Del
    * throws it away, right-drag or the arrows move the view, +/- zoom.  The
    * level is saved after every change, and comes out as a text code -- which
    * is what a .rb1l file holds -- so it can be pasted anywhere and brought
    * back.
    */
   public class EditorScreen extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;
      private static const BAR:int = 20;
      private static const PAL_W:int = 122;
      private static const STATUS_Y:int = 338;
      private static const ROW_H:int = 20;
      private static const ROWS:int = 13;
      private static const PAL_TOP:int = 66;
      private static const CHIP_H:int = 16;
      private static const CHIP_Y:int = STATUS_Y + 36;
      private static const GRID:int = 10;
      private static const STEP:Number = 15;

      private static const TOOL_PLACE:int = 0;
      private static const TOOL_PAN:int = 1;

      private static const CAT_ALL:int = 0;
      private static const CAT_PLAT:int = 1;
      private static const CAT_MOVE:int = 2;
      private static const CAT_HAZ:int = 3;
      private static const CAT_BAR:int = 4;
      private static const CAT_MISC:int = 5;

      private static const CAT_NAMES:Array = ["ALL","PLATFORM","MOVING","DANGER","BARRIER","OTHER"];
      private static const CAT_SHORT:Array = ["ALL","PLAT","MOVE","HAZ","BAR","ETC"];
      private static const CAT_COLOURS:Array = [0xE0E6EC,0x7FC4FF,0xFFC24A,0xFF6B6B,0xB58CFF,0x8FA3B0];
      private static const CAT_HINTS:Array = [
         "everything the game has",
         "stands still, the ball rests on it",
         "travels on its own",
         "touching it kills the ball",
         "a wall -- it stops the ball",
         "balls, jumpers and scenery"
      ];

      private var preloader:Preloader;

      private var board:Sprite;
      private var grid:Shape;
      private var hover:Shape;
      private var dropLine:Shape;
      private var maskShape:Shape;
      private var palette:Sprite;
      private var rowsLayer:Sprite;
      private var chipLayer:Sprite;
      private var chrome:Shape;
      private var markerStart:Sprite;
      private var markerGoal:Sprite;
      private var statusLeft:PixLabel;
      private var statusHint:PixLabel;
      private var trackShape:Shape;
      private var trackIdx:int = -1;
      private var trackEnd:int = -1;
      private var statusRight:PixLabel;
      private var pageLabel:PixLabel;
      private var toolLabel:PixLabel;
      private var toolButton:Sprite;
      private var snapButton:Sprite;
      private var searchBox:TextField;
      private var search:String = "";
      private var redoStack:Array = [];
      private var snap:Boolean = true;
      private var lastWheel:Number = 0;
      private var stageRef:Stage = null;
      private var modal:Sprite;
      private var barLayer:Sprite;
      private var levelId:String;
      private var failedPhase:String;
      private var wantedId:String;
      private var modalCode:TextField;
      private var modalIsInput:Boolean = false;
      private var modalNote:PixLabel;

      private var entries:Array;
      private var view:Array;
      private var category:int = CAT_ALL;
      private var page:int = 0;
      private var sel:int = 0;
      private var open:Boolean = false;

      private var partIndex:int = -1;
      private var partLayer:Sprite;
      private var partChips:Object = {};
      private var selShape:Shape;
      private var placedClips:Array = [];
      private var rowClips:Array = [];
      private var sizes:Object = {};
      private var undoStack:Array = [];

      private var camX:Number = 0;
      private var camY:Number = 0;
      private var zoom:Number = 1;
      /** The chip under the mouse, so the strip can say what it does. */
      private var hoverChip:String = "";
      /** The open dropdown, if the bar has one showing. */
      private var menuSprite:Sprite = null;
      private var canvasX:Number = PAL_W + 2;
      private var canvasY:Number = BAR;
      private var canvasW:Number = W - PAL_W - 2;
      private var canvasH:Number = STATUS_Y - BAR;

      private var dragIndex:int = -1;
      private var dragDX:Number = 0;
      private var dragDY:Number = 0;
      private var panning:Boolean = false;
      private var panMX:Number = 0;
      private var panMY:Number = 0;
      private var panCX:Number = 0;
      private var panCY:Number = 0;
      private var hovered:MovieClip = null;
      private var keys:Object = {};
      private var tool:int = TOOL_PLACE;
      private var pending:int = -1;
      private var fileRef:FileReference;

      public function EditorScreen(param1:Preloader, param2:String = null)
      {
         super();
         this.preloader = param1;
         this.wantedId = param2;
         Diag.note("editor: open");
         // the editor is built phase by phase, and a phase that throws is
         // named on the screen rather than left to take the whole screen with
         // it: a player can then say which part is missing
         this.phase("store", this.openStoredLevel);
         this.phase("entries", this.buildEntries);
         this.phase("chrome", this.drawChrome);
         this.phase("board", this.buildBoard);
         this.phase("palette", this.buildPalette);
         this.phase("view", this.rebuildView);
         this.phase("layout", this.rebuild);
         this.phase("camera", this.updateCamera);
         this.phase("status", this.updateStatus);
         if(this.failedPhase != null)
         {
            this.warnFailed();
         }
         addEventListener(Event.ADDED_TO_STAGE,this.onAdded);
         addEventListener(Event.REMOVED_FROM_STAGE,this.onRemoved);
         this.siteNote();
      }

      /**
       * The one thing the game should say about the editor it is not: a whole
       * level is easier to draw in a browser window than on a 550x400 stage,
       * and the folder carries `index.html` for exactly that.  The note is
       * written once, under the bar, and goes away with the first click.
       */
      private function siteNote() : void
      {
         if(this.statusHint == null)
         {
            return;
         }
         var line:String = "THE BIGGER EDITOR IS index.html -- FILE, THEN THE WEB EDITOR OPENS IT";
         this.statusHint.text = PixelText.fit(line,W - 8,1);
      }

      /**
       * One step of putting the editor together, and what to do if it fails.
       * A step that throws is remembered by name; the ones after it still run,
       * so a missing piece is a missing piece and not a dead price of screen.
       */
      private function phase(param1:String, param2:Function) : void
      {
         Diag.note("editor: " + param1);
         try
         {
            param2();
         }
         catch(e:Error)
         {
            if(this.failedPhase == null)
            {
               this.failedPhase = param1;
            }
            Diag.fail("editor/" + param1,e);
         }
      }

      /** Say, at the top of the editor, that a part of it is missing. */
      private function warnFailed() : void
      {
         var warn:PixLabel = new PixLabel(PixelText.fit("PART OF THE EDITOR IS MISSING: " + String(this.failedPhase).toUpperCase() + " -- CTRL+ALT+D",W - 16,1),1,Skin.INK,PixLabel.CENTER);
         warn.x = W / 2;
         warn.y = BAR + 2;
         warn.name = "editorWarn";
         this.mount(warn);
      }

      /** addChild, but a null is a missing piece rather than a thrown error. */
      private function mount(param1:DisplayObject, param2:DisplayObjectContainer = null) : DisplayObject
      {
         if(param1 == null)
         {
            Diag.note("editor: a piece came out null");
            return null;
         }
         var into:DisplayObjectContainer = param2 == null ? this : param2;
         into.addChild(param1);
         return param1;
      }

      /** The level this editor is on, from the levels kept on this computer. */
      private function openStoredLevel() : void
      {
         EditorState.load();
         // the level picked in YOUR LEVELS, or the one this computer was last
         // on: the editor never invents a level of its own, and never writes
         // one into the list behind the player's back
         var rec:Object = null;
         if(this.wantedId != null)
         {
            rec = Levels.get(this.wantedId);
            if(rec == null)
            {
               this.wantedId = null;
            }
         }
         if(rec == null && this.wantedId == null)
         {
            rec = Levels.current();
         }
         if(rec == null)
         {
            this.levelId = null;
            EditorState.clear();
            return;
         }
         this.levelId = String(rec.id);
         Levels.setCurrent(this.levelId);
         EditorState.fromCode(String(rec.code));
         Published.useLevel(rec);
      }

      // ---- the catalogue ----------------------------------------------------

      private function buildEntries() : void
      {
         this.entries = [{"special":"start","cat":CAT_ALL},{"special":"goal","cat":CAT_ALL}];
         var seen:Object = {};
         var i:int = 0;
         while(i < EditorBlocks.ALL.length)
         {
            var b:Object = EditorBlocks.ALL[i];
            var key:String = b.l + ":" + b.n;
            if(seen[key] == null)
            {
               seen[key] = true;
               this.entries.push({"block":i,"cat":this.categoryOf(String(b.n))});
            }
            i++;
         }
      }

      /** What a block does, guessed from what its level calls it. */
      private function categoryOf(param1:String) : int
      {
         var n:String = param1.toLowerCase();
         if(n.indexOf("kill") >= 0 || n.indexOf("axe") >= 0 || n.indexOf("danger") >= 0 || n.indexOf("boom") >= 0 || n.indexOf("voronka") >= 0 || n == "star")
         {
            return CAT_HAZ;
         }
         if(n.indexOf("barier") >= 0 || n.indexOf("wall") >= 0 || n.indexOf("gate") >= 0)
         {
            return CAT_BAR;
         }
         if(n.indexOf("move") >= 0 || n.indexOf("crank") >= 0 || n.indexOf("koleso") >= 0 || n.indexOf("koleco") >= 0 || n.indexOf("vagon") >= 0 || n.indexOf("train") >= 0 || n.indexOf("car") >= 0 || n.indexOf("skate") >= 0 || n.indexOf("spin") >= 0 || n.indexOf("roll") >= 0 || n.indexOf("drop") >= 0)
         {
            return CAT_MOVE;
         }
         if(n.indexOf("plat") >= 0 || n.indexOf("floor") >= 0 || n.indexOf("ceil") >= 0 || n.indexOf("potolok") >= 0 || n.indexOf("rampa") >= 0 || n.indexOf("step") >= 0 || n.indexOf("bridge") >= 0 || n.indexOf("cube") >= 0 || n.indexOf("box") >= 0 || n.indexOf("triangle") >= 0 || n.indexOf("luk") >= 0 || n.indexOf("pereval") >= 0 || n.indexOf("pol") >= 0 || n.indexOf("plato") >= 0)
         {
            return CAT_PLAT;
         }
         return CAT_MISC;
      }

      // ---- chrome -----------------------------------------------------------

      private function drawChrome() : void
      {
         this.phase("chrome/plate", this.chromePlate);
         this.phase("chrome/lines", this.chromeLines);
         this.phase("chrome/bar", this.chromeBar);
         this.phase("chrome/status", this.chromeStatus);
         this.phase("chrome/parts", this.buildPartPanel);
      }

      /** The flat colours the editor is drawn on. */
      private function chromePlate() : void
      {
         this.chrome = new Shape();
         this.chrome.graphics.beginFill(Skin.of(0x0A0E12));
         this.chrome.graphics.drawRect(0,0,W,H);
         this.chrome.graphics.endFill();
         this.chrome.graphics.beginFill(Skin.of(0x121A21));
         this.chrome.graphics.drawRect(0,0,W,BAR);
         this.chrome.graphics.beginFill(Skin.of(0x0E141A));
         this.chrome.graphics.drawRect(0,STATUS_Y,W,H - STATUS_Y);
         this.chrome.graphics.endFill();
         this.mount(this.chrome);
      }

      /** The hairlines between the strip, the canvas and the palette. */
      private function chromeLines() : void
      {
         var line:Shape = new Shape();
         line.graphics.beginFill(Skin.of(0x22303C));
         line.graphics.drawRect(0,BAR - 1,W,1);
         line.graphics.drawRect(0,STATUS_Y,W,1);
         this.mount(line);
      }

      /** The bar and its buttons. */
      private function chromeBar() : void
      {
         this.barLayer = new Sprite();
         this.mount(this.barLayer);
         this.buildBar();
      }

      /** The two lines along the bottom: what is under the ball, and where. */
      private function chromeStatus() : void
      {
         this.statusLeft = new PixLabel("",1,Skin.ink(0xE0E6EC),PixLabel.CENTER);
         this.statusLeft.x = W / 2;
         this.statusLeft.y = STATUS_Y + 3;
         this.statusLeft.name = "statusL";
         this.mount(this.statusLeft);

         this.statusRight = new PixLabel("",1,Skin.ink(0x7F8F9C),PixLabel.RIGHT);
         this.statusRight.x = W - 4;
         this.statusRight.y = STATUS_Y + 3;
         this.statusRight.name = "statusR";
         this.mount(this.statusRight);
      }

      /** How wide the whole bar would be at a given lettering size. */
      private function barWidth(param1:Array, param2:Number, param3:Number, param4:Number) : Number
      {
         var total:Number = 4;
         var i:int = 0;
         while(i < param1.length)
         {
            total += Math.ceil(PixLabel.widthOf(String(param1[i][1]),param2)) + param3 + param4;
            i++;
         }
         return total;
      }

      /**
       * The bar, put together from what each button says: the pinned ones
       * first, then the rest, and the lettering at the largest size that
       * still fits.  Right-click a button to pin it, again to let it go.
       */
      private function buildBar() : void
      {
         Diag.note("bar: start");
         while(this.barLayer.numChildren > 0)
         {
            this.barLayer.removeChildAt(0);
         }
         // seven things on the bar: the zoom, the map, three drawers for
         // everything else, and play.  A drawer is a line of words that opens
         // under its button, the way a tool bar groups itself instead of
         // growing a long row of buttons nobody can tell apart.
         var specs:Array = [
            ["zoomout","-",0x1E2A33],["fit","FIT",0x1E2A33],["zoomin","+",0x1E2A33],
            ["g:view","VIEW",0x24313C],["g:edit","EDIT",0x24313C],["g:file","FILE",0x2E5B75],
            ["play","PLAY",0x1B6B36]
         ];
         var all:Array = this.barSpecs();
         var ordered:Array = [];
         var pins:Array = this.pinnedList();
         var i:int = 0;
         while(i < pins.length)
         {
            var p:Array = this.specOf(all,String(pins[i]));
            if(p != null)
            {
               ordered.push(p);
            }
            i++;
         }
         var pinsShown:int = ordered.length;
         i = 0;
         while(i < specs.length)
         {
            if(!this.isPinned(String(specs[i][0])))
            {
               ordered.push(specs[i]);
            }
            i++;
         }

         Diag.note("bar: order");
         var scale:Number = 1;
         var pad:Number = 14;
         var gap:Number = 3;
         if(this.barWidth(ordered,scale,pad,gap) > W - 6)
         {
            scale = 0.75;
            pad = 11;
            gap = 2;
         }
         if(this.barWidth(ordered,scale,pad,gap) > W - 6)
         {
            scale = 0.7;
            pad = 9;
            gap = 2;
         }
         Diag.note("bar: size " + scale);
         var at:Number = 4;
         var k:int = 0;
         while(k < ordered.length)
         {
            var spec:Array = ordered[k];
            var word:String = String(spec[1]);
            var wide:Number = Math.ceil(PixLabel.widthOf(word,scale)) + pad;
            if(k == pinsShown && pinsShown > 0)
            {
               // where the pinned ones end
               var rule:Shape = new Shape();
               rule.graphics.beginFill(Skin.of(0x22303C));
               rule.graphics.drawRect(at - gap / 2,3,1,14);
               rule.graphics.endFill();
               this.barLayer.addChild(rule);
               at += 4;
            }
            Diag.note("bar: " + String(spec[0]));
            var b:Sprite = this.button(String(spec[0]),at,2,wide,16,word,spec[2],scale);
            b.addEventListener("rightClick",this.onPinButton);
            this.barLayer.addChild(b);
            if(spec[0] == "tool")
            {
               this.toolButton = b;
            }
            else if(spec[0] == "snap")
            {
               this.snapButton = b;
            }
            at += wide + gap;
            k++;
         }
         if(this.toolButton != null)
         {
            this.setToolLabel();
         }
      }

      /** Every button the editor has, whether it shows on the bar or in a drawer. */
      private function barSpecs() : Array
      {
         return [
            ["tool","PLACE",0x1E2A33],["pal","PAL",0x1E2A33],["snap","SNAP",0x1E2A33],
            ["undo","UNDO",0x1E2A33],["redo","REDO",0x1E2A33],["clear","CLEAR",0x5A2A2A],
            ["save","SAVE",0x1B6B36],["load","CODE",0x1E2A33],["publish","PUBLISH",0x2E5B75],
            ["levels","LEVELS",0x24313C],["ranks","RANKS",0x24313C],["exit","EXIT",0x5A2A2A]
         ];
      }

      /** What each drawer holds, said as it stands right now. */
      private function groupItems(param1:String) : Array
      {
         if(param1 == "g:view")
         {
            return [
               ["pal",this.palette.visible ? "HIDE THE PARTS PANEL" : "SHOW THE PARTS PANEL",0x1E2A33],
               ["snap",this.snap ? "GRID SNAP: ON" : "GRID SNAP: OFF",0x1E2A33],
               ["tool",this.tool == TOOL_PAN ? "MODE: DRAG THE MAP" : "MODE: PLACE BLOCKS",0x1E2A33],
               ["fit","FIT THE WHOLE MAP",0x1E2A33]
            ];
         }
         if(param1 == "g:edit")
         {
            return [
               ["undo","UNDO WHAT I JUST DID",0x1E2A33],
               ["redo","PUT IT BACK AGAIN",0x1E2A33],
               ["clear","ERASE EVERY BLOCK",0x5A2A2A]
            ];
         }
         if(param1 == "g:file")
         {
            return [
               ["levels","MY LEVELS",0x24313C],
               ["save","SAVE THIS LEVEL",0x1B6B36],
               ["load","PASTE A MAP CODE",0x1E2A33],
               ["publish","PUBLISH IT FOR OTHERS",0x2E5B75],
               ["ranks","THE LEADERBOARDS",0x24313C],
               ["site","THE WEB EDITOR IN index.html",0x2E5B75],
               ["exit","BACK TO THE MENU",0x5A2A2A]
            ];
         }
         return [];
      }

      /** Open a drawer under its button, or shut the one that is open. */
      private function toggleMenu(param1:String) : void
      {
         var wasOpen:Boolean = this.menuSprite != null && this.menuSprite.name == param1;
         this.closeMenu();
         if(wasOpen)
         {
            return;
         }
         var items:Array = this.groupItems(param1);
         if(items.length == 0)
         {
            return;
         }
         var wide:Number = 96;
         var i:int = 0;
         while(i < items.length)
         {
            wide = Math.max(wide,Math.ceil(PixLabel.widthOf(String(items[i][1]),0.85)) + 22);
            i++;
         }
         var s:Sprite = new Sprite();
         s.name = param1;
         var back:Shape = new Shape();
         Skin.plate(back.graphics,0,0,wide + 8,items.length * 20 + 12,6,Skin.BONE,2);
         s.addChild(back);
         i = 0;
         while(i < items.length)
         {
            var b:Sprite = this.button(String(items[i][0]),4,6 + i * 20,wide,18,String(items[i][1]),uint(items[i][2]),0.85);
            s.addChild(b);
            i++;
         }
         var opener:DisplayObject = this.barLayer.getChildByName(param1);
         s.x = opener == null ? 6 : Math.min(opener.x, W - wide - 12);
         s.y = BAR + 2;
         this.mount(s);
         this.menuSprite = s;
      }

      private function closeMenu() : void
      {
         if(this.menuSprite == null)
         {
            return;
         }
         if(this.menuSprite.parent != null)
         {
            this.menuSprite.parent.removeChild(this.menuSprite);
         }
         this.menuSprite = null;
      }

      private function specOf(param1:Array, param2:String) : Array
      {
         var i:int = 0;
         while(i < param1.length)
         {
            if(String(param1[i][0]) == param2)
            {
               return param1[i];
            }
            i++;
         }
         return null;
      }

      private function pinnedList() : Array
      {
         var st:* = EditorState.store();
         if(st == null)
         {
            return [];
         }
         var list:Array = st.data.pinned as Array;
         return list == null ? [] : list;
      }

      private function isPinned(param1:String) : Boolean
      {
         var list:Array = this.pinnedList();
         var i:int = 0;
         while(i < list.length)
         {
            if(String(list[i]) == param1)
            {
               return true;
            }
            i++;
         }
         return false;
      }

      /** Right click: this one goes to the head of the bar, or back. */
      private function onPinButton(param1:MouseEvent) : void
      {
         var s:DisplayObject = param1.currentTarget as DisplayObject;
         if(s == null)
         {
            return;
         }
         var id:String = s.name;
         var st:* = EditorState.store();
         if(st == null)
         {
            return;
         }
         var list:Array = this.pinnedList();
         var out:Array = [];
         var had:Boolean = false;
         var i:int = 0;
         while(i < list.length)
         {
            if(String(list[i]) == id)
            {
               had = true;
            }
            else
            {
               out.push(String(list[i]));
            }
            i++;
         }
         if(!had)
         {
            out.unshift(id);
         }
         st.data.pinned = out;
         try
         {
            st.flush();
         }
         catch(e:Error)
         {
         }
         this.buildBar();
         this.updateStatus(had ? "unpinned " + id : "pinned " + id + " to the front of the bar");
      }

      /**
       * The strip along the bottom: what the block under the cursor does, and
       * the knobs for the block that is selected.  A part's settings are its
       * own -- the same spike can kill in one place and be scenery elsewhere --
       * so they live here rather than in the palette.
       */
      private function buildPartPanel() : void
      {
         this.statusHint = new PixLabel("",1,Skin.ink(0x62808F),PixLabel.CENTER);
         this.statusHint.x = W / 2;
         this.statusHint.y = STATUS_Y + 18;
         this.statusHint.name = "statusHint";
         this.mount(this.statusHint);

         this.partLayer = new Sprite();
         this.partLayer.name = "partLayer";
         this.mount(this.partLayer);

         // sized by the longest word each chip can carry, not the one it starts with
         // id, what it starts as, and the longest word it can ever say -- the
         // width comes from the last, so no chip grows when its value changes
         var chips:Array = [
            ["kill","KILL","ANCHOR"],["anchor","ANCHOR","ANCHOR"],
            ["side","SIDE","SIDE"],["up","UP","UP"],
            ["speed","FAST","NORM"],["less","-","-"],
            ["dist","999 PX","999 PX"],["more","+","+"],
            ["close","X","X"]];
         var x:Number = 6;
         var i:int = 0;
         while(i < chips.length)
         {
            var wide:Number = Math.ceil(PixLabel.widthOf(String(chips[i][2]),1)) + 14;
            Diag.note("part: " + String(chips[i][0]));
            var b:Sprite = this.button("p:" + chips[i][0],x,CHIP_Y,wide,CHIP_H,"",0x1E2A33);
            this.partLayer.addChild(b);
            this.partChips[String(chips[i][0])] = b;
            // hovering one says what it does down in the strip
            b.addEventListener(MouseEvent.MOUSE_OVER,this.onChipOver);
            b.addEventListener(MouseEvent.MOUSE_OUT,this.onChipOut);
            x += wide + 5;
            i++;
         }
      }

      private function setChip(param1:String, param2:String, param3:uint) : void
      {
         var s:Sprite = this.partChips[param1] as Sprite;
         if(s == null)
         {
            return;
         }
         var l:PixLabel = s.getChildByName("label") as PixLabel;
         if(l != null)
         {
            l.text = param2;
         }
         var g:Shape = s.getChildAt(0) as Shape;
         if(g != null)
         {
            g.graphics.clear();
            Skin.chip(g.graphics,s.width,CHIP_H,Skin.of(param3),3);
         }
      }

      private function onChipOver(param1:MouseEvent) : void
      {
         var s:DisplayObject = param1.currentTarget as DisplayObject;
         this.hoverChip = s == null ? "" : s.name.substr(2);
         this.refreshHint();
      }

      private function onChipOut(param1:MouseEvent) : void
      {
         this.hoverChip = "";
         this.refreshHint();
      }

      /**
       * The line under the map: what the thing under the mouse does, or what
       * the selected block is set to, or -- with nothing picked -- how to
       * start.  The bar is only words; this is where they are explained.
       */
      private function refreshHint() : void
      {
         if(this.statusHint == null)
         {
            return;
         }
         var line:String = "";
         if(this.hoverChip.length > 0)
         {
            line = this.chipHelp(this.hoverChip);
         }
         var it:Object = this.partOf();
         if(line.length == 0 && it != null)
         {
            var def:Object = EditorBlocks.ALL[int(it.k)];
            line = PartSettings.describe(PartSettings.of(it,def));
         }
         if(line.length == 0)
         {
            line = this.tool == TOOL_PAN
               ? "PAN: DRAG THE MAP AROUND. PICK PLACE ON THE BAR TO PUT BLOCKS DOWN"
               : "PICK A BLOCK IN THE PANEL, THEN CLICK THE MAP. CLICK A BLOCK TO CHANGE IT";
         }
         this.statusHint.text = PixelText.fit(line,W - 8,1);
      }

      /** A sentence for each of the knobs along the bottom. */
      private function chipHelp(param1:String) : String
      {
         if(param1 == "kill")
         {
            return "KILL: THE BALL DIES WHEN IT TOUCHES THIS BLOCK. CLICK FOR SAFE";
         }
         if(param1 == "anchor")
         {
            return "ANCHOR: THIS BLOCK IS PINNED DOWN. CLICK TO LET IT MOVE";
         }
         if(param1 == "side")
         {
            return "SIDE: THE BLOCK SLIDES LEFT AND RIGHT";
         }
         if(param1 == "up")
         {
            return "UP: THE BLOCK SLIDES UP AND DOWN";
         }
         if(param1 == "speed")
         {
            return "SPEED: HOW FAST IT SLIDES. CLICK FOR SLOW, NORMAL, FAST";
         }
         if(param1 == "less")
         {
            return "STEP: HOW FAR IT GOES -- ONE PIXEL LESS";
         }
         if(param1 == "more")
         {
            return "STEP: HOW FAR IT GOES -- ONE PIXEL MORE";
         }
         if(param1 == "dist")
         {
            return "STEP: HOW FAR THE BLOCK SLIDES, IN PIXELS. AUTO FOLLOWS THE MAP";
         }
         if(param1 == "close")
         {
            return "X: LET GO OF THE BLOCK. ITS SETTINGS STAY AS THEY ARE";
         }
         return "";
      }

      /** The block that is selected, or -1. */
      private function partOf() : Object
      {
         if(this.partIndex < 0 || this.partIndex >= EditorState.layout.length)
         {
            return null;
         }
         return EditorState.layout[this.partIndex];
      }

      /** Move the selected part one step through the drawing order. */
      private function layerSelected(param1:int) : void
      {
         var from:int = this.partIndex;
         if(from < 0 || from >= EditorState.layout.length)
         {
            this.updateStatus("pick a part first -- then PAGE UP / PAGE DOWN moves it through the layers");
            return;
         }
         var to:int = from + param1;
         if(to < 0 || to >= EditorState.layout.length)
         {
            this.updateStatus(param1 > 0 ? "that part is already in front" : "that part is already behind");
            return;
         }
         this.pushUndo();
         var it:Object = EditorState.layout[from];
         EditorState.layout[from] = EditorState.layout[to];
         EditorState.layout[to] = it;
         this.rebuild();
         this.selectPart(to);
         this.updateStatus("layer " + (to + 1) + " of " + EditorState.layout.length);
      }

      private function selectPart(param1:int) : void
      {
         this.partIndex = param1;
         this.showPart();
      }

      private function showPart() : void
      {
         this.drawSelection();
         this.drawTracks();
         var it:Object = this.partOf();
         if(it == null)
         {
            this.setChip("kill","KILL",0x141B21);
            this.setChip("anchor","ANCHOR",0x141B21);
            this.setChip("side","SIDE",0x141B21);
            this.setChip("up","UP",0x141B21);
            this.setChip("speed","NORM",0x141B21);
            this.setChip("less","-",0x141B21);
            this.setChip("dist","AUTO",0x141B21);
            this.setChip("more","+",0x141B21);
            this.setChip("close","X",0x141B21);
            this.updateStatus();
            return;
         }
         var def:Object = EditorBlocks.ALL[int(it.k)];
         var s:Object = PartSettings.of(it,def);
         var moves:Boolean = int(s.m) != PartSettings.MOVE_NONE;
         this.setChip("kill",int(s.k) != 0 ? "KILL" : "SAFE",int(s.k) != 0 ? 0x8C2B2B : 0x1E2A33);
         this.setChip("anchor",int(s.a) != 0 ? "ANCHOR" : "FREE",int(s.a) != 0 ? 0x1E2A33 : 0x255B7A);
         this.setChip("side","SIDE",int(s.m) == PartSettings.MOVE_X ? 0x1B5B7A : 0x1E2A33);
         this.setChip("up","UP",int(s.m) == PartSettings.MOVE_Y ? 0x1B5B7A : 0x1E2A33);
         this.setChip("speed",int(s.v) == 0 ? "SLOW" : int(s.v) == 2 ? "FAST" : "NORM",moves ? 0x1E2A33 : 0x141B21);
         this.setChip("less","-",moves ? 0x1E2A33 : 0x141B21);
         this.setChip("more","+",moves ? 0x1E2A33 : 0x141B21);
         this.setChip("dist",int(s.r) > 0 ? int(s.r) + " PX" : "AUTO",moves ? (int(s.r) > 0 ? 0x1B5B7A : 0x1E2A33) : 0x141B21);
         this.setChip("close","X",0x33202A);
         this.statusLeft.text = PixelText.fit("PART " + String(def.n).toUpperCase(),240,1);
         this.statusRight.text = this.sizeOf(int(it.k));
         this.refreshHint();
      }

      /**
       * What a clip actually draws, leaving out invisible helpers.
       *
       * `getBounds` takes in every child, including ones a level keeps out of
       * sight, which is why a small block could show a big outline -- and be
       * caught by a click that missed it.
       */
      private function visibleBounds(param1:MovieClip) : Rectangle
      {
         if(param1 == null)
         {
            return null;
         }
         var out:Rectangle = null;
         var stack:Array = [param1];
         while(stack.length > 0)
         {
            var node:DisplayObject = stack.pop() as DisplayObject;
            if(node == null)
            {
               continue;
            }
            if(node != param1 && !node.visible)
            {
               continue;
            }
            var mc:MovieClip = node as MovieClip;
            if(mc != null && mc.numChildren > 0)
            {
               var k:int = 0;
               while(k < mc.numChildren)
               {
                  stack.push(mc.getChildAt(k));
                  k++;
               }
               continue;
            }
            try
            {
               var r:Rectangle = node.getBounds(param1);
               if(r != null && (r.width > 0.5 || r.height > 0.5))
               {
                  out = out == null ? r : out.union(r);
               }
            }
            catch(e:Error)
            {
            }
         }
         if(out == null)
         {
            try
            {
               out = param1.getBounds(param1);
            }
            catch(e2:Error)
            {
               out = null;
            }
         }
         return out;
      }

      /** A clip's own bounds, moved out into the editor's coordinates. */
      private function boundsIn(param1:Rectangle, param2:MovieClip) : Rectangle
      {
         if(param1 == null || param2 == null)
         {
            return null;
         }
         try
         {
            var tl:Point = param2.localToGlobal(new Point(param1.x,param1.y));
            var br:Point = param2.localToGlobal(new Point(param1.x + param1.width,param1.y + param1.height));
            return new Rectangle(tl.x,tl.y,br.x - tl.x,br.y - tl.y);
         }
         catch(e:Error)
         {
            return param1;
         }
      }

      private function drawSelection() : void
      {
         if(this.selShape == null)
         {
            return;
         }
         this.selShape.graphics.clear();
         if(this.partIndex < 0 || this.partIndex >= this.placedClips.length)
         {
            return;
         }
         var c:MovieClip = this.placedClips[this.partIndex].clip as MovieClip;
         if(c == null || c.parent == null)
         {
            return;
         }
         var b:Rectangle = this.boundsIn(this.visibleBounds(c),c);
         if(b == null)
         {
            return;
         }
         this.selShape.graphics.lineStyle(2,Skin.of(0x9BE86A),0.95);
         this.selShape.graphics.drawRect(b.x - 1,b.y - 1,b.width + 2,b.height + 2);
      }

      /** One knob: whatever it says now, pressed, it says the other thing. */
      private function togglePart(param1:String) : void
      {
         var it:Object = this.partOf();
         if(it == null)
         {
            return;
         }
         var s:Object = PartSettings.of(it,EditorBlocks.ALL[int(it.k)]);
         if(param1 == "less" || param1 == "more")
         {
            if(int(s.m) == PartSettings.MOVE_NONE)
            {
               return;
            }
            var now:int = this.trackLength(it,s);
            var wanted:int = param1 == "more" ? now + 20 : now - 20;
            wanted = Math.round(wanted / 10) * 10;
            s.r = wanted < 20 ? 20 : (wanted > 1000 ? 1000 : wanted);
         }
         else
         {
            this.pushUndo();
            if(param1 == "kill")
            {
               s.k = int(s.k) != 0 ? 0 : 1;
            }
            else if(param1 == "anchor")
            {
               s.a = int(s.a) != 0 ? 0 : 1;
            }
            else if(param1 == "side")
            {
               s.m = int(s.m) == PartSettings.MOVE_X ? PartSettings.MOVE_NONE : PartSettings.MOVE_X;
               if(int(s.r) <= 0)
               {
                  s.r = this.trackLength(it,s);
               }
            }
            else if(param1 == "up")
            {
               s.m = int(s.m) == PartSettings.MOVE_Y ? PartSettings.MOVE_NONE : PartSettings.MOVE_Y;
               if(int(s.r) <= 0)
               {
                  s.r = this.trackLength(it,s);
               }
            }
            else if(param1 == "speed")
            {
               s.v = (int(s.v) + 1) % 3;
            }
         }
         this.applyPart(it,s);
      }

      /** Write a part's settings back, and show what it now does. */
      private function applyPart(param1:Object, param2:Object) : void
      {
         param1.s = {"k":int(param2.k),"a":int(param2.a),"m":int(param2.m),"v":int(param2.v),"r":int(param2.r)};
         EditorState.save();
         this.showPart();
      }

      /** How far a part travels: what was set by hand, or a multiple of its own size. */
      private function trackLength(param1:Object, param2:Object) : int
      {
         if(int(param2.r) > 0)
         {
            return int(param2.r);
         }
         var i:int = EditorState.layout.indexOf(param1);
         var c:MovieClip = i >= 0 && i < this.placedClips.length ? this.placedClips[i].clip as MovieClip : null;
         var size:Number = 80;
         if(c != null)
         {
            size = int(param2.m) == PartSettings.MOVE_Y ? c.height : c.width;
            if(size < 20)
            {
               size = 80;
            }
         }
         return Math.round(size * PartSettings.reachOf(int(param2.v)));
      }

      /**
       * The line every moving part will travel, drawn where it will travel it,
       * with handles on the selected one's ends to set how far it goes.
       */
      private function drawTracks() : void
      {
         if(this.trackShape == null)
         {
            return;
         }
         this.trackShape.graphics.clear();
         var zoom:Number = this.zoom <= 0 ? 1 : this.zoom;
         var i:int = 0;
         while(i < EditorState.layout.length)
         {
            var it:Object = EditorState.layout[i];
            var s:Object = PartSettings.of(it,EditorBlocks.ALL[int(it.k)]);
            if(int(s.m) == PartSettings.MOVE_NONE)
            {
               i++;
               continue;
            }
            var chosen:Boolean = i == this.partIndex;
            var span:Number = this.trackLength(it,s);
            var sideways:Boolean = int(s.m) == PartSettings.MOVE_X;
            var col:uint = chosen ? 0x9BE86A : 0x2F7E96;
            var x0:Number = Number(it.x);
            var y0:Number = Number(it.y);
            var x1:Number = sideways ? x0 + span : x0;
            var y1:Number = sideways ? y0 : y0 + span;
            var tick:Number = 5 / zoom;
            this.trackShape.graphics.lineStyle(chosen ? 2 : 1,col,chosen ? 0.95 : 0.45);
            this.trackShape.graphics.moveTo(x0,y0);
            this.trackShape.graphics.lineTo(x1,y1);
            this.trackShape.graphics.lineStyle(1,col,chosen ? 0.95 : 0.45);
            this.trackShape.graphics.moveTo(x0,y0);
            this.trackShape.graphics.lineTo(x0 + (sideways ? 0 : tick),y0 + (sideways ? tick : 0));
            this.trackShape.graphics.moveTo(x0,y0);
            this.trackShape.graphics.lineTo(x0 - (sideways ? 0 : tick),y0 - (sideways ? tick : 0));
            this.trackShape.graphics.moveTo(x1,y1);
            this.trackShape.graphics.lineTo(x1 + (sideways ? 0 : tick),y1 + (sideways ? tick : 0));
            this.trackShape.graphics.moveTo(x1,y1);
            this.trackShape.graphics.lineTo(x1 - (sideways ? 0 : tick),y1 - (sideways ? tick : 0));
            if(chosen)
            {
               var box:Number = 7 / zoom;
               this.trackShape.graphics.beginFill(Skin.of(0x9BE86A),0.95);
               this.trackShape.graphics.drawRect(x0 - box / 2,y0 - box / 2,box,box);
               this.trackShape.graphics.drawRect(x1 - box / 2,y1 - box / 2,box,box);
               this.trackShape.graphics.endFill();
            }
            i++;
         }
      }

      /** Which end of the selected part's track the pointer is on, if either. */
      private function trackHandleAt(param1:Number, param2:Number) : int
      {
         var it:Object = this.partOf();
         if(it == null)
         {
            return -1;
         }
         var s:Object = PartSettings.of(it,EditorBlocks.ALL[int(it.k)]);
         if(int(s.m) == PartSettings.MOVE_NONE)
         {
            return -1;
         }
         var wx:Number = this.toWorldX(param1);
         var wy:Number = this.toWorldY(param2);
         var span:Number = this.trackLength(it,s);
         var sideways:Boolean = int(s.m) == PartSettings.MOVE_X;
         var near:Number = 11 / (this.zoom <= 0 ? 1 : this.zoom);
         var fx:Number = sideways ? Number(it.x) + span : Number(it.x);
         var fy:Number = sideways ? Number(it.y) : Number(it.y) + span;
         if(Math.abs(wx - fx) <= near && Math.abs(wy - fy) <= near)
         {
            return 1;
         }
         if(Math.abs(wx - Number(it.x)) <= near && Math.abs(wy - Number(it.y)) <= near)
         {
            return 0;
         }
         return -1;
      }

      /** Dragging a track handle sets how far the part goes, in tens of pixels. */
      private function dragTrackTo(param1:Number, param2:Number) : void
      {
         var it:Object = this.partOf();
         if(it == null || this.trackIdx < 0)
         {
            return;
         }
         var s:Object = PartSettings.of(it,EditorBlocks.ALL[int(it.k)]);
         var sideways:Boolean = int(s.m) == PartSettings.MOVE_X;
         var wx:Number = this.toWorldX(param1);
         var wy:Number = this.toWorldY(param2);
         var far:Number = sideways ? wx - Number(it.x) : wy - Number(it.y);
         var px:int = Math.round(Math.abs(far) / 10) * 10;
         if(px < 20)
         {
            px = 20;
         }
         if(px > 1000)
         {
            px = 1000;
         }
         if(int(s.r) == px)
         {
            return;
         }
         s.r = px;
         it.s = {"k":int(s.k),"a":int(s.a),"m":int(s.m),"v":int(s.v),"r":px};
         this.showPart();
      }

      private function buildBoard() : void
      {
         this.board = new Sprite();
         this.board.name = "board";
         this.board.x = this.canvasX;
         this.board.y = this.canvasY;
         this.mount(this.board);

         this.maskShape = new Shape();
         this.mount(this.maskShape);
         this.board.mask = this.maskShape;

         this.grid = new Shape();
         this.board.addChild(this.grid);

         this.markerStart = this.marker(0x4FC3F7,"S");
         this.markerStart.name = "markStart";
         this.board.addChild(this.markerStart);
         this.markerGoal = this.marker(0x9BE86A,"G");
         this.markerGoal.name = "markGoal";
         this.board.addChild(this.markerGoal);

         this.dropLine = new Shape();
         this.board.addChild(this.dropLine);

         this.trackShape = new Shape();
         this.trackShape.name = "tracks";
         this.board.addChild(this.trackShape);

         this.hover = new Shape();
         this.mount(this.hover);

         this.selShape = new Shape();
         this.selShape.name = "selShape";
         this.mount(this.selShape);

         this.board.mouseEnabled = false;
         this.board.mouseChildren = false;

         addEventListener(MouseEvent.MOUSE_DOWN,this.onScreenDown);
         addEventListener(MouseEvent.MOUSE_WHEEL,this.onWheel);

         this.maskShape.graphics.clear();
         this.maskShape.graphics.beginFill(Skin.of(0x000000));
         this.maskShape.graphics.drawRect(this.canvasX + 1,this.canvasY,this.canvasW - 1,this.canvasH);
         this.maskShape.graphics.endFill();
      }

      private function buildPalette() : void
      {
         this.palette = new Sprite();
         this.palette.name = "palette";
         // the panel carries its own background and its own edge: hiding it
         // has to leave map behind, not a pale column of nothing
         var back:Shape = new Shape();
         back.graphics.beginFill(Skin.of(0x0E141A));
         back.graphics.drawRect(0,BAR,PAL_W,STATUS_Y - BAR);
         back.graphics.endFill();
         back.graphics.beginFill(Skin.of(0x22303C));
         back.graphics.drawRect(PAL_W,BAR,1,STATUS_Y - BAR);
         back.graphics.endFill();
         this.palette.addChild(back);
         this.mount(this.palette);

         this.chipLayer = new Sprite();
         this.palette.addChild(this.chipLayer);
         var i:int = 0;
         while(i < 6)
         {
            var chip:Sprite = this.button("c:" + i,4 + (i % 3) * 40,24 + int(i / 3) * 14,36,12,String(CAT_SHORT[i]),0x16212A);
            this.chipLayer.addChild(chip);
            var dot:Shape = new Shape();
            dot.graphics.beginFill(uint(CAT_COLOURS[i]));
            dot.graphics.drawRect(0,0,3,3);
            chip.addChild(dot);
            dot.x = 2;
            dot.y = 4;
            i++;
         }
         this.positionChips();

         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 10;
         fmt.color = Skin.ink(0xDDE6EC);
         this.searchBox = new TextField();
         this.searchBox.defaultTextFormat = fmt;
         this.searchBox.background = true;
         this.searchBox.backgroundColor = 0x05080B;
         this.searchBox.border = true;
         this.searchBox.borderColor = 0x2E4453;
         this.searchBox.x = 4;
         this.searchBox.y = 54;
         this.searchBox.width = PAL_W - 8;
         this.searchBox.height = 14;
         this.searchBox.type = TextFieldType.INPUT;
         this.searchBox.text = "";
         this.searchBox.name = "search";
         this.searchBox.addEventListener(Event.CHANGE,this.onSearch);
         this.palette.addChild(this.searchBox);

         this.rowsLayer = new Sprite();
         this.palette.addChild(this.rowsLayer);

         this.addButton("prev",4,328,20,14,"<",0x16212A);
         this.addButton("next",PAL_W - 24,328,20,14,">",0x16212A);
         this.pageLabel = new PixLabel("",1,Skin.ink(0x7F8F9C),PixLabel.CENTER);
         this.pageLabel.x = PAL_W / 2;
         this.pageLabel.y = 331;
         this.palette.addChild(this.pageLabel);
      }

      private function positionChips() : void
      {
         var i:int = 0;
         while(i < 6)
         {
            var chip:Sprite = this.chipLayer.getChildAt(i) as Sprite;
            if(chip != null)
            {
               chip.alpha = this.category == i ? 1 : 0.55;
            }
            i++;
         }
      }

      // ---- buttons ----------------------------------------------------------

      private function addButton(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint, param8:Number = 1) : Sprite
      {
         var s:Sprite = this.button(param1,param2,param3,param4,param5,param6,param7,param8);
         addChild(s);
         return s;
      }

      private function button(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint, param8:Number = 1) : Sprite
      {
         var s:Sprite = new Sprite();
         var l:PixLabel = new PixLabel(param6,param8,Skin.ink(0xE8EEF2),PixLabel.CENTER);
         // a width of zero means "as wide as what it says, plus a margin", so
         // a button cannot come out narrower than its own word
         var w:Number = param4;
         if(w <= 0)
         {
            w = Math.ceil(l.lineWidth) + 18;
         }
         var g:Shape = new Shape();
         Skin.chip(g.graphics,w,param5,Skin.of(param7),3);
         s.addChild(g);
         l.x = Math.round(w / 2);
         l.centreIn(param5);
         l.name = "label";
         s.addChild(l);
         s.x = param2;
         s.y = param3;
         s.name = param1;
         s.buttonMode = true;
         s.mouseChildren = false;
         s.addEventListener(MouseEvent.CLICK,this.onButton);
         return s;
      }

      private function onButton(param1:MouseEvent) : void
      {
         var s:DisplayObject = param1.currentTarget as DisplayObject;
         if(s == null)
         {
            return;
         }
         var id:String = s.name;
         if(id == "g:view" || id == "g:edit" || id == "g:file")
         {
            this.toggleMenu(id);
            return;
         }
         if(this.menuSprite != null)
         {
            this.closeMenu();
         }
         if(id.indexOf("p:") == 0)
         {
            var what:String = id.substr(2);
            if(what == "close")
            {
               this.selectPart(-1);
            }
            else if(what != "dist")
            {
               this.togglePart(what);
            }
            return;
         }
         if(id.indexOf("c:") == 0)
         {
            this.category = int(id.substr(2));
            this.positionChips();
            this.rebuildView();
            return;
         }
         if(id == "zoomout")
         {
            this.setZoom(this.zoom / 1.5);
         }
         else if(id == "zoomin")
         {
            this.setZoom(this.zoom * 1.5);
         }
         else if(id == "fit")
         {
            this.fit();
         }
         else if(id == "tool")
         {
            this.tool = this.tool == TOOL_PLACE ? TOOL_PAN : TOOL_PLACE;
            this.setToolLabel();
         }
         else if(id == "pal")
         {
            this.setPaletteOpen(this.palette.visible);
         }
         else if(id == "play")
         {
            this.play();
         }
         else if(id == "save")
         {
            this.showSave();
         }
         else if(id == "load")
         {
            this.showImport();
         }
         else if(id == "publish")
         {
            this.showPublish();
         }
         else if(id == "site")
         {
            WebBridge.openSite();
            this.updateStatus("index.html opens in your default browser -- it needs one that can still run Flash");
         }
         else if(id == "levels")
         {
            this.saveCurrent();
            var lib:LevelsScreen = new LevelsScreen(this.preloader,this);
            lib.name = "levelsScreen";
            addChild(lib);
         }
         else if(id == "clear")
         {
            this.pushUndo();
            this.partIndex = -1;
            EditorState.clear();
            this.rebuild();
            this.updateCamera();
            this.fit();
            this.updateStatus("level cleared");
         }
         else if(id == "exit")
         {
            this.exit();
         }
         else if(id == "ranks")
         {
            this.openRanks();
         }
         else if(id == "snap")
         {
            this.snap = !this.snap;
            var l:PixLabel = this.snapButton == null ? null : this.snapButton.getChildByName("label") as PixLabel;
            if(l != null)
            {
               l.text = this.snap ? "SNAP" : "FREE";
               l.colourOf = Skin.ink(this.snap ? 0xE8EEF2 : 0xFFC24A);
            }
         }
         else if(id == "undo")
         {
            this.undo();
         }
         else if(id == "redo")
         {
            this.redo();
         }
         else if(id == "prev")
         {
            this.page--;
            this.showPage();
         }
         else if(id == "next")
         {
            this.page++;
            this.showPage();
         }
         else if(id == "m:copy")
         {
            this.copyCode();
         }
         else if(id == "m:file")
         {
            this.saveFile();
         }
         else if(id == "m:open")
         {
            this.openFile();
         }
         else if(id == "m:load")
         {
            this.applyCode(this.modalCode == null ? "" : this.modalCode.text);
         }
         else if(id == "m:done" || id == "m:cancel")
         {
            this.closeModal();
         }
      }

      private function setToolLabel() : void
      {
         if(this.toolButton == null)
         {
            return;
         }
         var l:PixLabel = this.toolButton.getChildByName("label") as PixLabel;
         if(l != null)
         {
            l.text = this.tool == TOOL_PAN ? "PAN" : "PLACE";
         }
      }

      // ---- the palette ------------------------------------------------------

      private function onSearch(param1:Event) : void
      {
         this.search = this.searchBox == null ? "" : this.searchBox.text.toLowerCase();
         this.rebuildView();
      }

      private function matches(param1:Object) : Boolean
      {
         if(this.search == "")
         {
            return true;
         }
         var name:String = param1.special == null ? String(EditorBlocks.ALL[int(param1.block)].n) : (param1.special == "start" ? "ball start" : "exit goal");
         return name.toLowerCase().indexOf(this.search) >= 0;
      }

      private function rebuildView() : void
      {
         this.view = [];
         var i:int = 0;
         while(i < this.entries.length)
         {
            var e:Object = this.entries[i];
            if((this.category == CAT_ALL || e.special != null || int(e.cat) == this.category) && this.matches(e))
            {
               this.view.push(e);
            }
            i++;
         }
         this.page = 0;
         this.showPage();
      }

      private function showPage() : void
      {
         var pages:int = Math.max(1,Math.ceil(this.view.length / ROWS));
         if(this.page >= pages)
         {
            this.page = pages - 1;
         }
         if(this.page < 0)
         {
            this.page = 0;
         }
         this.clearRowClips();
         while(this.rowsLayer.numChildren > 0)
         {
            this.rowsLayer.removeChildAt(0);
         }
         var i:int = 0;
         while(i < ROWS)
         {
            var idx:int = this.page * ROWS + i;
            if(idx >= this.view.length)
            {
               break;
            }
            this.rowsLayer.addChild(this.paletteRow(idx,PAL_TOP + i * ROW_H));
            i++;
         }
         this.pageLabel.text = (this.page + 1) + "/" + pages;
         this.updateSelectionBox();
      }

      /** The art in the rows goes back to the pool the rows are thrown away. */
      private function clearRowClips() : void
      {
         var i:int = 0;
         while(i < this.rowClips.length)
         {
            var rec:Object = this.rowClips[i];
            var c:MovieClip = rec.clip as MovieClip;
            if(c != null && c.parent != null)
            {
               c.parent.removeChild(c);
               ArtFactory.put(int(rec.l),String(rec.n),c);
            }
            i++;
         }
         this.rowClips = [];
      }

      private function paletteRow(param1:int, param2:Number) : Sprite
      {
         var row:Sprite = new Sprite();
         var e:Object = this.view[param1];
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,2,param2,PAL_W - 4,ROW_H,param1 % 2 == 0 ? Skin.PAPER : Skin.ROW_ALT);
         row.addChild(bg);

         var cat:int = e.special != null ? CAT_ALL : int(e.cat);
         var dot:Shape = new Shape();
         dot.graphics.beginFill(uint(CAT_COLOURS[cat]));
         dot.graphics.drawRect(0,0,3,ROW_H - 4);
         dot.x = 2;
         dot.y = param2 + 2;
         row.addChild(dot);

         var art:Sprite = new Sprite();
         art.name = "preview";
         art.x = 8;
         art.y = param2 + 2;
         row.addChild(art);
         if(e.special != null)
         {
            var m:Sprite = this.marker(e.special == "start" ? 0x4FC3F7 : 0x9BE86A,e.special == "start" ? "S" : "G");
            m.x = 12;
            m.y = 9;
            art.addChild(m);
         }
         else
         {
            var clip:MovieClip = ArtFactory.take(int(EditorBlocks.ALL[int(e.block)].l),String(EditorBlocks.ALL[int(e.block)].n));
            if(clip != null)
            {
               var b:Rectangle = clip.getBounds(clip);
               var w:Number = Math.max(1,b.width);
               var h:Number = Math.max(1,b.height);
               var s:Number = Math.min(30 / w,18 / h);
               clip.scaleX = s;
               clip.scaleY = s;
               clip.x = 15 - (b.x + w / 2) * s;
               clip.y = 9 - (b.y + h / 2) * s;
               art.addChild(clip);
               this.rowClips.push({"clip":clip,"l":int(EditorBlocks.ALL[int(e.block)].l),"n":String(EditorBlocks.ALL[int(e.block)].n)});
            }
         }

         var name:String = e.special != null ? (e.special == "start" ? "BALL START" : "EXIT") : String(EditorBlocks.ALL[int(e.block)].n);
         var l:PixLabel = new PixLabel(PixelText.fit(name,74,1),1,Skin.INK);
         l.x = 42;
         l.y = param2;
         l.centreIn(ROW_H);
         row.addChild(l);

         row.name = String(param1);
         row.mouseChildren = false;
         row.addEventListener(MouseEvent.CLICK,this.onRowClick);
         if(param1 == this.selectedRow())
         {
            var box:Shape = new Shape();
            box.graphics.beginFill(Skin.of(0x1E88E5),0.18);
            box.graphics.drawRect(2,param2,PAL_W - 4,ROW_H);
            box.graphics.endFill();
            box.graphics.beginFill(Skin.of(0x4FC3F7));
            box.graphics.drawRect(2,param2,2,ROW_H);
            box.graphics.endFill();
            row.addChildAt(box,0);
         }
         return row;
      }

      private function selectedRow() : int
      {
         var i:int = this.page * ROWS;
         while(i < this.page * ROWS + ROWS)
         {
            if(i == this.sel)
            {
               return i;
            }
            i++;
         }
         return -1;
      }

      private function onRowClick(param1:MouseEvent) : void
      {
         var row:DisplayObject = param1.currentTarget as DisplayObject;
         if(row == null)
         {
            return;
         }
         this.pending = int(row.name);
      }

      private function updateSelectionBox() : void
      {
         this.updateStatus();
      }

      private function applyPending() : void
      {
         if(this.pending < 0)
         {
            return;
         }
         var idx:int = this.pending;
         this.pending = -1;
         if(idx == this.sel)
         {
            return;
         }
         this.sel = idx;
         this.showPage();
      }

      // ---- the level on the board ------------------------------------------

      private function rebuild() : void
      {
         var i:int = 0;
         while(i < this.placedClips.length)
         {
            var rec:Object = this.placedClips[i];
            var c:MovieClip = rec.clip as MovieClip;
            if(c != null)
            {
               if(c.parent == this.board)
               {
                  this.board.removeChild(c);
               }
               ArtFactory.put(int(rec.l),String(rec.n),c);
            }
            i++;
         }
         this.placedClips = [];
         i = 0;
         while(i < EditorState.layout.length)
         {
            var it:Object = EditorState.layout[i];
            var def:Object = EditorBlocks.ALL[int(it.k)];
            var clip:MovieClip = ArtFactory.take(int(def.l),String(def.n));
            if(clip != null)
            {
               clip.x = Number(it.x);
               clip.y = Number(it.y);
               clip.rotation = Number(it.rot);
               this.board.addChild(clip);
            }
            this.placedClips.push({"clip":clip,"l":int(def.l),"n":String(def.n)});
            i++;
         }
         if(this.partIndex >= EditorState.layout.length)
         {
            this.partIndex = -1;
         }
         this.showPart();
      }

      private function indexOfClip(param1:DisplayObject) : int
      {
         if(param1 == null)
         {
            return -1;
         }
         var i:int = 0;
         while(i < this.placedClips.length)
         {
            if(this.placedClips[i].clip === param1)
            {
               return i;
            }
            i++;
         }
         return -1;
      }

      /**
       * The block under the pointer: its own pixels first, so a click that
       * lands beside a shape misses it, and failing that the outline the
       * editor draws -- which is what the player sees and aims at.
       */
      private function clipUnder(param1:Number, param2:Number) : MovieClip
      {
         // what is drawn last is what the eye sees on top, so that is what the
         // pointer picks -- which is also what makes a part inside another one
         // reachable, once it has been brought to the front
         var i:int = this.board.numChildren - 1;
         while(i >= 0)
         {
            var c:MovieClip = this.board.getChildAt(i) as MovieClip;
            if(c != null && c.parent == this.board)
            {
               try
               {
                  if(c.hitTestPoint(param1,param2,true))
                  {
                     return c;
                  }
               }
               catch(e:Error)
               {
               }
            }
            i--;
         }
         i = this.board.numChildren - 1;
         while(i >= 0)
         {
            var d:MovieClip = this.board.getChildAt(i) as MovieClip;
            if(d != null && d.parent == this.board)
            {
               var b:Rectangle = this.boundsIn(this.visibleBounds(d),d);
               if(b != null && param1 >= b.x && param1 <= b.x + b.width && param2 >= b.y && param2 <= b.y + b.height)
               {
                  return d;
               }
            }
            i--;
         }
         return null;
      }

      // ---- camera -----------------------------------------------------------

      private function toWorldX(param1:Number) : Number
      {
         return (param1 - this.canvasX) / this.zoom + this.camX;
      }

      private function toWorldY(param1:Number) : Number
      {
         return (param1 - this.canvasY) / this.zoom + this.camY;
      }

      private function snapX(param1:Number) : Number
      {
         var v:Number = this.toWorldX(param1);
         return this.snap ? Math.round(v / GRID) * GRID : Math.round(v);
      }

      private function snapY(param1:Number) : Number
      {
         var v:Number = this.toWorldY(param1);
         return this.snap ? Math.round(v / GRID) * GRID : Math.round(v);
      }

      /**
       * A world point in the "quantised" form the text code carries: tens of
       * pixels, and rounded here so the code and the level agree.
       */
      private function quant(param1:Number) : Number
      {
         return Math.round(param1 / 10) * 10;
      }

      private function setZoom(param1:Number) : void
      {
         this.zoomAt(param1,this.canvasX + this.canvasW / 2,this.canvasY + this.canvasH / 2);
      }

      /** Zoom, keeping the level point under (sx,sy) where it is on screen. */
      private function zoomAt(param1:Number, param2:Number, param3:Number) : void
      {
         var z:Number = Math.max(0.3,Math.min(3,param1));
         if(z == this.zoom)
         {
            return;
         }
         var wx:Number = this.toWorldX(param2);
         var wy:Number = this.toWorldY(param3);
         this.zoom = z;
         this.camX = wx - (param2 - this.canvasX) / z;
         this.camY = wy - (param3 - this.canvasY) / z;
         this.updateCamera();
      }

      /** A placed block's box, in the level's own coordinates. */
      private function rectOf(param1:int) : Rectangle
      {
         if(param1 < 0 || param1 >= this.placedClips.length)
         {
            return null;
         }
         var c:MovieClip = this.placedClips[param1].clip as MovieClip;
         if(c == null)
         {
            return null;
         }
         try
         {
            return c.getBounds(this.board);
         }
         catch(e:Error)
         {
            return null;
         }
      }

      /** The first thing the ball would land on below (x,y), or null over a void. */
      private function groundUnder(param1:Number, param2:Number) : Rectangle
      {
         var best:Rectangle = null;
         var i:int = 0;
         while(i < this.placedClips.length)
         {
            var r:Rectangle = this.rectOf(i);
            if(r != null && r.width > 1 && param1 >= r.left - 14 && param1 <= r.right + 14 && r.top >= param2 - 8)
            {
               if(best == null || r.top < best.top)
               {
                  best = r;
               }
            }
            i++;
         }
         return best;
      }

      /** The block (x,y) is inside, if any -- the ball would start stuck. */
      private function insideBlock(param1:Number, param2:Number) : Rectangle
      {
         var i:int = 0;
         while(i < this.placedClips.length)
         {
            var r:Rectangle = this.rectOf(i);
            if(r != null && r.width > 1 && param1 > r.left - 8 && param1 < r.right + 8 && param2 > r.top + 2 && param2 < r.bottom - 2)
            {
               return r;
            }
            i++;
         }
         return null;
      }

      /**
       * Put the ball somewhere it can actually play: out of any block it is
       * standing in, and above something solid.  Over a void it is moved over
       * the block nearest the middle of the view, which is the part of the
       * level being looked at.
       */
      private function fixStart() : void
      {
         if(EditorState.layout.length == 0)
         {
            return;
         }
         var moved:Boolean = false;
         var stuck:Rectangle = this.insideBlock(EditorState.startX,EditorState.startY);
         if(stuck != null)
         {
            EditorState.startY = Math.round((stuck.top - 34) / 10) * 10;
            moved = true;
         }
         if(this.groundUnder(EditorState.startX,EditorState.startY) == null)
         {
            var cx:Number = this.camX + this.canvasW / 2 / this.zoom;
            var cy:Number = this.camY + this.canvasH / 2 / this.zoom;
            var best:Rectangle = null;
            var bestD:Number = 1e9;
            var i:int = 0;
            while(i < this.placedClips.length)
            {
               var r:Rectangle = this.rectOf(i);
               if(r != null && r.width > 4)
               {
                  var dx:Number = r.left + r.width / 2 - cx;
                  var dy:Number = r.top + r.height / 2 - cy;
                  var d:Number = dx * dx + dy * dy;
                  if(d < bestD)
                  {
                     bestD = d;
                     best = r;
                  }
               }
               i++;
            }
            if(best != null)
            {
               EditorState.startX = Math.round((best.left + best.width / 2) / 10) * 10;
               EditorState.startY = Math.round((best.top - 50) / 10) * 10;
               moved = true;
            }
         }
         if(moved)
         {
            EditorState.startSet = true;
            EditorState.save();
            this.updateCamera();
         }
      }

      /** A dashed line from the ball's start down to what it lands on. */
      private function updateDrop() : void
      {
         if(this.dropLine == null)
         {
            return;
         }
         this.dropLine.graphics.clear();
         var ground:Rectangle = this.groundUnder(EditorState.startX,EditorState.startY);
         var colour:uint = ground == null ? 0xFF6B6B : 0x4FC3F7;
         var bottom:Number = ground == null ? EditorState.startY + 500 : ground.top;
         var w:Number = 1 / this.zoom;
         this.dropLine.graphics.beginFill(colour,ground == null ? 0.5 : 0.35);
         var y:Number = EditorState.startY + 11;
         while(y < bottom)
         {
            this.dropLine.graphics.drawRect(EditorState.startX - w / 2,y,w,6 / this.zoom);
            y += 14 / this.zoom;
         }
         this.dropLine.graphics.endFill();
      }

      private function updateCamera() : void
      {
         if(this.board == null)
         {
            return;
         }
         this.board.scaleX = this.zoom;
         this.board.scaleY = this.zoom;
         this.board.x = this.canvasX - this.camX * this.zoom;
         this.board.y = this.canvasY - this.camY * this.zoom;
         this.drawGrid();
         this.markerStart.scaleX = this.markerStart.scaleY = 1 / this.zoom;
         this.markerGoal.scaleX = this.markerGoal.scaleY = 1 / this.zoom;
         this.markerStart.x = EditorState.startX;
         this.markerStart.y = EditorState.startY;
         this.markerGoal.x = EditorState.goalX;
         this.markerGoal.y = EditorState.goalY;
         this.updateDrop();
         this.drawSelection();
         this.drawTracks();
      }

      private function drawGrid() : void
      {
         if(this.grid == null)
         {
            return;
         }
         this.grid.graphics.clear();
         var worldW:Number = this.canvasW / this.zoom;
         var worldH:Number = this.canvasH / this.zoom;
         var minor:Number = 1 / this.zoom;
         // the grid is drawn over whatever the canvas is this theme, so it
         // gets a line that reads on that colour rather than a fixed navy
         this.grid.graphics.lineStyle(minor,Skin.dark() ? 0x34464F : 0x1B2A35,1);
         var x:Number = Math.floor(this.camX / 50) * 50;
         while(x < this.camX + worldW)
         {
            this.grid.graphics.moveTo(x,this.camY);
            this.grid.graphics.lineTo(x,this.camY + worldH);
            x += 50;
         }
         var y:Number = Math.floor(this.camY / 50) * 50;
         while(y < this.camY + worldH)
         {
            this.grid.graphics.moveTo(this.camX,y);
            this.grid.graphics.lineTo(this.camX + worldW,y);
            y += 50;
         }
         this.grid.graphics.lineStyle(minor,Skin.dark() ? 0x4C6373 : 0x2E4453,1);
         var x2:Number = Math.floor(this.camX / 250) * 250;
         while(x2 < this.camX + worldW)
         {
            this.grid.graphics.moveTo(x2,this.camY);
            this.grid.graphics.lineTo(x2,this.camY + worldH);
            x2 += 250;
         }
         var y2:Number = Math.floor(this.camY / 250) * 250;
         while(y2 < this.camY + worldH)
         {
            this.grid.graphics.moveTo(this.camX,y2);
            this.grid.graphics.lineTo(this.camX + worldW,y2);
            y2 += 250;
         }
      }

      /** Frame everything built, or give up and show the origin. */
      private function fit() : void
      {
         if(EditorState.layout.length == 0)
         {
            this.zoom = 1;
            this.camX = -40;
            this.camY = 0;
            this.updateCamera();
            return;
         }
         var minX:Number = Number(EditorState.layout[0].x);
         var maxX:Number = minX;
         var minY:Number = Number(EditorState.layout[0].y);
         var maxY:Number = minY;
         var i:int = 1;
         while(i < EditorState.layout.length)
         {
            var it:Object = EditorState.layout[i];
            minX = Math.min(minX,Number(it.x));
            maxX = Math.max(maxX,Number(it.x));
            minY = Math.min(minY,Number(it.y));
            maxY = Math.max(maxY,Number(it.y));
            i++;
         }
         minX = Math.min(minX,EditorState.startX) - 80;
         maxX = Math.max(maxX,EditorState.goalX) + 80;
         minY = Math.min(minY,EditorState.startY) - 80;
         maxY = Math.max(maxY,EditorState.goalY) + 80;
         var z:Number = Math.min(this.canvasW / (maxX - minX),this.canvasH / (maxY - minY),1.2);
         this.zoom = Math.max(0.3,Math.min(2.5,z));
         this.camX = (minX + maxX) / 2 - this.canvasW / 2 / this.zoom;
         this.camY = (minY + maxY) / 2 - this.canvasH / 2 / this.zoom;
         this.updateCamera();
      }

      // ---- mouse and keys ---------------------------------------------------

      private function onScreenDown(param1:MouseEvent) : void
      {
         if(this.modal != null)
         {
            return;
         }
         // a click away from an open drawer shuts it -- but not one on the
         // drawer itself, which has to live long enough to be clicked
         if(this.menuSprite != null && this.mouseY > BAR)
         {
            var box:Rectangle = this.menuSprite.getRect(this);
            if(box == null || !box.contains(this.mouseX,this.mouseY))
            {
               this.closeMenu();
            }
         }
         // A click on the level takes the keyboard back from the search box.
         try
         {
            if(stage != null && stage.focus is TextField)
            {
               stage.focus = null;
            }
         }
         catch(e:Error)
         {
         }
         if(this.mouseX < this.canvasX || this.mouseX > this.canvasX + this.canvasW)
         {
            return;
         }
         if(this.mouseY < this.canvasY || this.mouseY > this.canvasY + this.canvasH)
         {
            return;
         }
         var button:int = this.buttonOf(param1);
         if(this.tool == TOOL_PAN || button == 2)
         {
            this.panning = true;
            this.panMX = this.mouseX;
            this.panMY = this.mouseY;
            this.panCX = this.camX;
            this.panCY = this.camY;
            return;
         }
         if(this.tool == TOOL_PLACE)
         {
            var handle:int = this.trackHandleAt(this.mouseX,this.mouseY);
            if(handle >= 0)
            {
               this.pushUndo();
               this.trackIdx = this.partIndex;
               this.trackEnd = handle;
               return;
            }
         }
         var under:MovieClip = this.clipUnder(this.mouseX,this.mouseY);
         var idx:int = this.indexOfClip(under);
         if(idx >= 0)
         {
            this.selectPart(idx);
            this.pushUndo();
            this.dragIndex = idx;
            this.dragDX = Number(EditorState.layout[idx].x) - this.toWorldX(this.mouseX);
            this.dragDY = Number(EditorState.layout[idx].y) - this.toWorldY(this.mouseY);
            return;
         }
         var e:Object = this.view[this.sel];
         if(e == null)
         {
            return;
         }
         if(e.special != null)
         {
            this.pushUndo();
            if(e.special == "start")
            {
               EditorState.startX = this.snapX(this.mouseX);
               EditorState.startY = this.snapY(this.mouseY);
               EditorState.startSet = true;
               this.updateCamera();
               EditorState.save();
               this.updateStatus("ball starts here");
            }
            else
            {
               EditorState.goalX = this.snapX(this.mouseX);
               EditorState.goalY = this.snapY(this.mouseY);
               this.updateCamera();
               EditorState.save();
               this.updateStatus("exit is here");
            }
            return;
         }
         this.pushUndo();
         this.partIndex = -1;
         var item:Object = {"k":int(e.block),"x":this.snapX(this.mouseX),"y":this.snapY(this.mouseY),"rot":0};
         EditorState.layout.push(item);
         this.rebuild();
         this.dragIndex = EditorState.layout.length - 1;
         this.dragDX = 0;
         this.dragDY = 0;
         EditorState.save();
         this.updateStatus();
      }

      private function onStageMove(param1:MouseEvent) : void
      {
         if(this.overlayOpen())
         {
            return;
         }
         if(this.modal != null)
         {
            return;
         }
         if(this.panning)
         {
            this.camX = this.panCX - (this.mouseX - this.panMX) / this.zoom;
            this.camY = this.panCY - (this.mouseY - this.panMY) / this.zoom;
            this.updateCamera();
            return;
         }
         if(this.trackIdx >= 0)
         {
            this.dragTrackTo(this.mouseX,this.mouseY);
            return;
         }
         if(this.dragIndex >= 0 && this.dragIndex < EditorState.layout.length)
         {
            var it:Object = EditorState.layout[this.dragIndex];
            // while the finger is down the block sits exactly under it; the
            // grid only takes hold when it is let go, so nothing jumps away
            it.x = this.toWorldX(this.mouseX) + this.dragDX;
            it.y = this.toWorldY(this.mouseY) + this.dragDY;
            var c:MovieClip = this.placedClips.length > this.dragIndex ? this.placedClips[this.dragIndex].clip as MovieClip : null;
            if(c != null)
            {
               c.x = Number(it.x);
               c.y = Number(it.y);
            }
            this.drawSelection();
            return;
         }
         if(this.mouseX < this.canvasX || this.mouseX > this.canvasX + this.canvasW || this.mouseY < this.canvasY || this.mouseY > this.canvasY + this.canvasH)
         {
            this.hover.graphics.clear();
            this.hovered = null;
            return;
         }
         this.hovered = this.clipUnder(this.mouseX,this.mouseY);
         this.hover.graphics.clear();
         if(this.hovered != null)
         {
            var b:Rectangle = this.boundsIn(this.visibleBounds(this.hovered),this.hovered);
            if(b != null)
            {
               this.hover.graphics.lineStyle(1,Skin.of(0x4FC3F7),0.9);
               this.hover.graphics.drawRect(b.x - 0.5,b.y - 0.5,b.width + 1,b.height + 1);
            }
         }
      }

      private function onStageUp(param1:MouseEvent) : void
      {
         if(this.overlayOpen())
         {
            return;
         }
         if(this.panning)
         {
            this.panning = false;
            return;
         }
         if(this.trackIdx >= 0)
         {
            this.trackIdx = -1;
            this.trackEnd = -1;
            EditorState.save();
            this.showPart();
            return;
         }
         if(this.dragIndex >= 0)
         {
            if(this.dragIndex < EditorState.layout.length)
            {
               var put:Object = EditorState.layout[this.dragIndex];
               put.x = this.snap ? Math.round(Number(put.x) / GRID) * GRID : Math.round(Number(put.x));
               put.y = this.snap ? Math.round(Number(put.y) / GRID) * GRID : Math.round(Number(put.y));
               this.rebuild();
               this.selectPart(this.dragIndex);
            }
            this.dragIndex = -1;
            EditorState.save();
            this.updateStatus();
         }
      }

      private function onWheel(param1:MouseEvent) : void
      {
         var d:Number = 0;
         try
         {
            d = param1.delta;
         }
         catch(e:Error)
         {
            return;
         }
         if(d == 0)
         {
            return;
         }
         var now:Number = new Date().time;
         if(now - this.lastWheel < 40)
         {
            return;
         }
         this.lastWheel = now;
         this.zoomAt(d > 0 ? this.zoom / 1.25 : this.zoom * 1.25,this.mouseX,this.mouseY);
      }

      /** Whether a text field has the keyboard, as the search box and the code box do. */
      private function typing() : Boolean
      {
         try
         {
            return stage != null && stage.focus is TextField;
         }
         catch(e:Error)
         {
            return false;
         }
      }

      private function onKeyDown(param1:KeyboardEvent) : void
      {
         if(this.overlayOpen())
         {
            return;
         }
         if(this.modal == null && this.typing())
         {
            return;
         }
         if(this.modal != null)
         {
            if(param1.keyCode == Keyboard.ESCAPE)
            {
               this.closeModal();
            }
            return;
         }
         var code:int = param1.keyCode;
         if(code == Keyboard.ESCAPE && this.menuSprite != null)
         {
            // escape shuts the open drawer rather than the whole editor
            this.closeMenu();
            return;
         }
         switch(code)
         {
            case Keyboard.LEFT:
            case 65:
            case Keyboard.RIGHT:
            case 68:
            case Keyboard.UP:
            case 87:
            case Keyboard.DOWN:
            case 83:
               this.keys[code] = true;
               return;
            case 82:
               this.rotateHovered(param1.shiftKey ? 90 : STEP);
               break;
            case Keyboard.PAGE_UP:
            case 221:
               this.layerSelected(1);
               this.swallow(param1);
               break;
            case Keyboard.PAGE_DOWN:
            case 219:
               this.layerSelected(-1);
               this.swallow(param1);
               break;
            case Keyboard.DELETE:
            case Keyboard.BACKSPACE:
               this.deleteHovered();
               this.swallow(param1);
               break;
            case 67:
               this.duplicateHovered();
               break;
            case 90:
               this.undo();
               break;
            case 70:
               this.fit();
               break;
            case 187:
            case 107:
               this.setZoom(this.zoom * 1.25);
               break;
            case 189:
            case 109:
               this.setZoom(this.zoom / 1.25);
               break;
            case 32:
               this.tool = this.tool == TOOL_PLACE ? TOOL_PAN : TOOL_PLACE;
               this.setToolLabel();
               this.swallow(param1);
               break;
            default:
               return;
         }
      }

      private function onKeyUp(param1:KeyboardEvent) : void
      {
         delete this.keys[param1.keyCode];
      }

      private function onFrame(param1:Event) : void
      {
         this.applyPending();
         var speed:Number = 8 / this.zoom;
         var moved:Boolean = false;
         if(this.keys[Keyboard.LEFT] || this.keys[65])
         {
            this.camX -= speed;
            moved = true;
         }
         if(this.keys[Keyboard.RIGHT] || this.keys[68])
         {
            this.camX += speed;
            moved = true;
         }
         if(this.keys[Keyboard.UP] || this.keys[87])
         {
            this.camY -= speed;
            moved = true;
         }
         if(this.keys[Keyboard.DOWN] || this.keys[83])
         {
            this.camY += speed;
            moved = true;
         }
         if(moved)
         {
            this.updateCamera();
         }
      }

      // ---- editing ----------------------------------------------------------

      private function pushUndo() : void
      {
         this.undoStack.push(EditorState.cloneLayout());
         if(this.undoStack.length > 40)
         {
            this.undoStack.shift();
         }
      }

      private function undo() : void
      {
         if(this.undoStack.length == 0)
         {
            this.updateStatus("nothing to undo");
            return;
         }
         this.redoStack.push(EditorState.cloneLayout());
         EditorState.layout = this.undoStack.pop() as Array;
         this.rebuild();
         EditorState.save();
         this.updateStatus("undone");
      }

      private function redo() : void
      {
         if(this.redoStack.length == 0)
         {
            this.updateStatus("nothing to redo");
            return;
         }
         this.undoStack.push(EditorState.cloneLayout());
         EditorState.layout = this.redoStack.pop() as Array;
         this.rebuild();
         EditorState.save();
         this.updateStatus("redone");
      }

      private function rotateHovered(param1:Number) : void
      {
         var idx:int = this.indexOfClip(this.hovered);
         if(idx < 0)
         {
            this.updateStatus("point at a block, then R");
            return;
         }
         this.pushUndo();
         var it:Object = EditorState.layout[idx];
         it.rot = (Number(it.rot) + param1) % 360;
         var c:MovieClip = this.placedClips[idx].clip as MovieClip;
         if(c != null)
         {
            c.rotation = Number(it.rot);
         }
         EditorState.save();
         this.updateStatus("turned to " + int(it.rot) + " degrees");
      }

      private function deleteHovered() : void
      {
         var idx:int = this.indexOfClip(this.hovered);
         if(idx < 0)
         {
            if(EditorState.layout.length > 0)
            {
               idx = EditorState.layout.length - 1;
            }
            else
            {
               return;
            }
         }
         this.pushUndo();
         EditorState.layout.splice(idx,1);
         this.hovered = null;
         this.hover.graphics.clear();
         this.rebuild();
         EditorState.save();
         this.updateStatus();
      }

      private function duplicateHovered() : void
      {
         var idx:int = this.indexOfClip(this.hovered);
         if(idx < 0)
         {
            this.updateStatus("point at a block, then C");
            return;
         }
         this.pushUndo();
         var it:Object = EditorState.layout[idx];
         var copy:Object = {"k":int(it.k),"x":Number(it.x) + 40,"y":Number(it.y) - 40,"rot":Number(it.rot)};
         EditorState.layout.push(copy);
         this.rebuild();
         EditorState.save();
         this.updateStatus("copied");
      }

      // ---- save and load ----------------------------------------------------

      private function showExport() : void
      {
         EditorState.save();
         this.saveCurrent();
         var code:String = EditorState.toCode();
         var copied:Boolean = false;
         try
         {
            System.setClipboard(code);
            copied = true;
         }
         catch(e:Error)
         {
            copied = false;
         }
         this.openModal("LEVEL CODE",copied ? "copied to the clipboard -- it is in the box too" : "select the box and copy it",code,false);
      }

      private function showImport() : void
      {
         this.openModal("PASTE A LEVEL CODE","click the box, paste the code, then LOAD",EditorState.toCode(),true);
      }

      /** The long text of the level, in a box that can be copied. */
      public function showCodeBox() : void
      {
         this.showExport();
      }

      /** SAVE: put the level in the list, asking for a name the first time. */
      private function showSave() : void
      {
         if(this.levelId != null)
         {
            this.saveCurrent();
            var rec:Object = Levels.get(this.levelId);
            this.updateStatus("saved" + (rec == null ? "" : " as " + String(rec.name).toLowerCase()));
            return;
         }
         EditorState.save();
         this.closeModal();
         this.modalIsInput = false;
         this.modal = new Sprite();
         var shade:Shape = new Shape();
         shade.graphics.beginFill(0x000000,0.55);
         shade.graphics.drawRect(0,0,W,H);
         shade.graphics.endFill();
         this.modal.addChild(shade);

         var panel:Shape = new Shape();
         Skin.plate(panel.graphics,60,110,W - 120,170,16);
         this.modal.addChild(panel);

         var title:PixLabel = new PixLabel("SAVE THIS LEVEL",2,Skin.INK);
         title.x = 78;
         title.y = 122;
         this.modal.addChild(title);

         var hint:PixLabel = new PixLabel("A NAME FOR IT -- IT SITS IN YOUR LEVELS FROM NOW ON",1,Skin.MUTED);
         hint.x = 78;
         hint.y = 150;
         this.modal.addChild(hint);

         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 14;
         fmt.color = Skin.INK;
         var field:TextField = new TextField();
         field.defaultTextFormat = fmt;
         field.background = true;
         field.backgroundColor = Skin.PAPER;
         field.border = true;
         field.borderColor = Skin.INK;
         field.type = TextFieldType.INPUT;
         field.maxChars = 24;
         field.x = 78;
         field.y = 168;
         field.width = W - 156;
         field.height = 24;
         field.text = "MY LEVEL";
         field.name = "saveName";
         this.modal.addChild(field);

         this.modalButton("saveGo",78,216,120,26,"SAVE",0x1B6B36);
         this.modalButton("saveClose",206,216,110,26,"CANCEL",0x1E2A33);
         addChild(this.modal);
         try
         {
            stage.focus = field;
         }
         catch(e:Error)
         {
         }
      }

      /** Put what the editor holds back into the level it belongs to. */
      private function saveCurrent() : void
      {
         if(this.levelId == null)
         {
            return;
         }
         Levels.touch(this.levelId,EditorState.toCode());
         Published.useLevel(Levels.get(this.levelId));
      }

      /** Open another of the kept levels: its code becomes the editor's. */
      public function reloadFromLibrary(param1:String) : void
      {
         var rec:Object = param1 == null ? null : Levels.get(param1);
         if(rec == null)
         {
            // a level that is not saved yet: the editor holds it, the list
            // does not know it, and nothing is written until SAVE
            this.saveCurrent();
            this.levelId = null;
            EditorState.clear();
            EditorState.save();
            Published.none();
            this.rebuild();
            this.updateCamera();
            this.fit();
            this.updateStatus("a new level -- SAVE names it and keeps it");
            return;
         }
         this.saveCurrent();
         this.levelId = String(rec.id);
         Levels.setCurrent(this.levelId);
         EditorState.fromCode(String(rec.code));
         EditorState.save();
         Published.useLevel(rec);
         this.rebuild();
         this.updateCamera();
         this.fit();
         this.updateStatus("editing " + String(rec.name).toLowerCase());
      }

      /**
       * Publish the level: name it, send its code, and read back the short ID
       * anybody can type to play it -- with the code itself in a box, because
       * that long text is still the level and is what a copy keeps.
       */
      private function showPublish() : void
      {
         this.closeModal();
         // what is published is the level as it stands, not the level as it
         // was when it was last saved
         this.saveCurrent();
         this.modalIsInput = false;
         this.modal = new Sprite();
         var shade:Shape = new Shape();
         shade.graphics.beginFill(0x000000,0.55);
         shade.graphics.drawRect(0,0,W,H);
         shade.graphics.endFill();
         this.modal.addChild(shade);

         var panel:Shape = new Shape();
         Skin.plate(panel.graphics,40,80,W - 80,240,16);
         this.modal.addChild(panel);

         var title:PixLabel = new PixLabel("PUBLISH THIS LEVEL",2,Skin.INK);
         title.x = 58;
         title.y = 90;
         this.modal.addChild(title);

         var hint:PixLabel = new PixLabel("A NAME FOR IT -- ANYONE WITH THE ID CAN PLAY IT",1,Skin.MUTED);
         hint.x = 58;
         hint.y = 116;
         this.modal.addChild(hint);

         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 14;
         fmt.color = Skin.INK;
         var nameField:TextField = new TextField();
         nameField.defaultTextFormat = fmt;
         nameField.background = true;
         nameField.backgroundColor = Skin.PAPER;
         nameField.border = true;
         nameField.borderColor = Skin.INK;
         nameField.type = TextFieldType.INPUT;
         nameField.maxChars = 24;
         nameField.x = 58;
         nameField.y = 132;
         nameField.width = W - 116;
         nameField.height = 24;
         var mine:Object = this.levelId == null ? null : Levels.get(this.levelId);
         nameField.text = mine == null ? "MY LEVEL" : String(mine.name);
         nameField.name = "publishName";
         this.modal.addChild(nameField);

         var answer:PixLabel = new PixLabel("",1,Skin.MUTED);
         answer.x = 58;
         answer.y = 164;
         answer.name = "publishAnswer";
         this.modal.addChild(answer);

         var code:TextField = new TextField();
         code.defaultTextFormat = fmt;
         code.background = true;
         code.backgroundColor = Skin.PAPER;
         code.border = true;
         code.borderColor = Skin.INK;
         code.multiline = true;
         code.wordWrap = true;
         code.selectable = true;
         code.x = 58;
         code.y = 186;
         code.width = W - 116;
         code.height = 56;
         code.text = EditorState.toCode();
         code.name = "publishCode";
         this.modal.addChild(code);

         this.modalButton("publishGo",58,254,120,26,"PUBLISH",0x1B6B36);
         this.modalButton("publishClose",186,254,110,26,"CLOSE",0x1E2A33);

         addChild(this.modal);
         try
         {
            stage.focus = nameField;
         }
         catch(e:Error)
         {
         }
      }

      /** A button in a modal: the same chip as everywhere else. */
      private function modalButton(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : void
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param4,param5,Skin.of(param7),4);
         s.addChild(g);
         var l:PixLabel = new PixLabel(param6,1,Skin.INK,PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.centreIn(param5);
         l.name = "label";
         s.addChild(l);
         s.x = param2;
         s.y = param3;
         s.name = param1;
         s.buttonMode = true;
         s.mouseChildren = false;
         s.addEventListener(MouseEvent.CLICK,this.onModalButton);
         this.modal.addChild(s);
      }

      private function onModalButton(param1:MouseEvent) : void
      {
         var s:DisplayObject = param1.currentTarget as DisplayObject;
         var id:String = s == null ? "" : s.name;
         if(id == "publishClose" || id == "saveClose")
         {
            this.closeModal();
            return;
         }
         if(id == "saveGo")
         {
            var nameField2:TextField = this.modal.getChildByName("saveName") as TextField;
            var mine:String = nameField2 == null ? "" : nameField2.text;
            if(mine.length == 0)
            {
               mine = "MY LEVEL";
            }
            this.levelId = Levels.put(mine,EditorState.toCode());
            this.closeModal();
            this.updateStatus("saved as " + mine.toLowerCase());
            return;
         }
         if(id != "publishGo")
         {
            return;
         }
         var nameField:TextField = this.modal.getChildByName("publishName") as TextField;
         var answer:PixLabel = this.modal.getChildByName("publishAnswer") as PixLabel;
         var name:String = nameField == null ? "" : nameField.text;
         if(answer != null)
         {
            answer.text = "PUBLISHING...";
         }
         var self:EditorScreen = this;
         Published.publish(EditorState.toCode(),name,function(param1:Boolean, param2:Object):void
         {
            if(answer == null)
            {
               return;
            }
            if(param1 && param2 != null && param2.id != null)
            {
               var liveId:String = String(param2.id);
               // a level that was already saved keeps its number; one that was
               // never saved stays unsaved -- publishing is not a save
               if(self.levelId != null)
               {
                  Levels.markPublished(self.levelId,liveId);
                  Published.useLevel(Levels.get(self.levelId));
               }
               else
               {
                  Published.playingId = liveId;
                  Published.playingName = name;
                  Published.playingMaker = Profile.getName();
               }
               answer.text = PixelText.fit("PUBLISHED -- LEVEL ID " + liveId, W - 116,1);
               answer.colourOf = Skin.ink(0x9BE86A);
               self.statusLeft.text = PixelText.fit("LEVEL IS LIVE AS " + liveId + " -- ANYONE TYPES THAT IN FIND A LEVEL",W - 16,1);
               return;
            }
            var why:String = param2 == null || param2.error == null ? "NO ANSWER" : String(param2.error).toUpperCase();
            if(param2 != null && why.indexOf("REACH") >= 0)
            {
               why = "NO ANSWER -- THE WORKER NEEDS REDEPLOYING";
            }
            answer.text = PixelText.fit("COULD NOT PUBLISH: " + why, W - 116,1);
            answer.colourOf = Skin.ink(0xFF7B72);
         });
      }

      private function openModal(param1:String, param2:String, param3:String, param4:Boolean) : void
      {
         this.closeModal();
         this.modalIsInput = param4;
         this.modal = new Sprite();
         var shade:Shape = new Shape();
         shade.graphics.beginFill(Skin.of(0x000000),0.8);
         shade.graphics.drawRect(0,0,W,H);
         shade.graphics.endFill();
         this.modal.addChild(shade);

         var panel:Shape = new Shape();
         Skin.plate(panel.graphics,24,80,W - 48,240,16);
         this.modal.addChild(panel);

         var title:PixLabel = new PixLabel(param1,2,Skin.INK);
         title.x = 38;
         title.y = 92;
         this.modal.addChild(title);

         var hint:PixLabel = new PixLabel(PixelText.fit(param2,470,1),1,Skin.MUTED);
         hint.x = 38;
         hint.y = 118;
         this.modal.addChild(hint);

         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 10;
         fmt.color = Skin.INK;
         var tf:TextField = new TextField();
         tf.defaultTextFormat = fmt;
         tf.background = true;
         tf.backgroundColor = Skin.PAPER;
         tf.border = true;
         tf.borderColor = Skin.INK;
         tf.multiline = true;
         tf.wordWrap = true;
         tf.x = 38;
         tf.y = 136;
         tf.width = W - 76;
         tf.height = 110;
         tf.selectable = true;
         if(param4)
         {
            tf.type = TextFieldType.INPUT;
            tf.text = "";
         }
         else
         {
            tf.text = param3;
         }
         this.modal.addChild(tf);
         this.modalCode = tf;

         this.modalNote = new PixLabel("",1,Skin.ink(0xFFC24A));
         this.modalNote.x = 34;
         this.modalNote.y = 236;
         this.modal.addChild(this.modalNote);

         if(param4)
         {
            this.addModalButton("m:load",34,272,60,18,"LOAD",0x1B6B36);
            this.addModalButton("m:open",100,272,60,18,"FILE",0x1E2A33);
            this.addModalButton("m:cancel",W - 94,272,60,18,"CANCEL",0x1E2A33);
         }
         else
         {
            this.addModalButton("m:copy",34,272,60,18,"COPY",0x1E2A33);
            this.addModalButton("m:file",100,272,60,18,"FILE",0x1E2A33);
            this.addModalButton("m:done",W - 94,272,60,18,"DONE",0x1B6B36);
         }

         addChild(this.modal);
         try
         {
            if(param4)
            {
               stage.focus = tf;
            }
         }
         catch(e:Error)
         {
         }
         this.setChildIndex(this.modal,this.numChildren - 1);
      }

      private function addModalButton(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : void
      {
         var s:Sprite = this.button(param1,param2,param3,param4,param5,param6,param7);
         this.modal.addChild(s);
      }

      private function closeModal() : void
      {
         if(this.modal == null)
         {
            return;
         }
         try
         {
            if(stage != null && stage.focus == this.modalCode)
            {
               stage.focus = null;
            }
         }
         catch(e:Error)
         {
         }
         if(this.modal.parent == this)
         {
            removeChild(this.modal);
         }
         this.modal = null;
         this.modalCode = null;
      }

      private function copyCode() : void
      {
         if(this.modalCode == null)
         {
            return;
         }
         try
         {
            System.setClipboard(this.modalCode.text);
            this.modalNote.text = "copied";
         }
         catch(e:Error)
         {
            this.modalNote.text = "no clipboard here -- select and copy";
         }
      }

      private function saveFile() : void
      {
         var code:String = this.modalCode == null ? EditorState.toCode() : this.modalCode.text;
         try
         {
            var fr:FileReference = new FileReference();
            fr.save(code,"level.rb1l");
            if(this.modalNote != null)
            {
               this.modalNote.text = "saving level.rb1l";
            }
         }
         catch(e:Error)
         {
            if(this.modalNote != null)
            {
               this.modalNote.text = "no file dialogs here -- use the code";
            }
         }
      }

      private function openFile() : void
      {
         try
         {
            var fr:FileReference = new FileReference();
            fr.addEventListener(Event.SELECT,this.onFileSelected);
            fr.addEventListener(Event.COMPLETE,this.onFileLoaded);
            fr.addEventListener(IOErrorEvent.IO_ERROR,this.onFileError);
            this.fileRef = fr;
            fr.browse([new FileFilter("Red Ball level","*.rb1l")]);
         }
         catch(e:Error)
         {
            if(this.modalNote != null)
            {
               this.modalNote.text = "no file dialogs here -- paste the code";
            }
         }
      }

      private function onFileSelected(param1:Event) : void
      {
         try
         {
            this.fileRef.load();
         }
         catch(e:Error)
         {
            if(this.modalNote != null)
            {
               this.modalNote.text = "could not open that file";
            }
         }
      }

      private function onFileLoaded(param1:Event) : void
      {
         try
         {
            var ba:ByteArray = this.fileRef.data as ByteArray;
            this.applyCode(ba.readUTFBytes(ba.length));
         }
         catch(e:Error)
         {
            if(this.modalNote != null)
            {
               this.modalNote.text = "could not read that file";
            }
         }
      }

      private function onFileError(param1:Event) : void
      {
         if(this.modalNote != null)
         {
            this.modalNote.text = "could not read that file";
         }
      }

      private function applyCode(param1:String) : void
      {
         var err:String = EditorState.fromCode(param1);
         if(err != null)
         {
            if(this.modalNote != null)
            {
               this.modalNote.text = err;
            }
            else
            {
               this.updateStatus(err);
            }
            return;
         }
         this.pushUndo();
         this.rebuild();
         EditorState.save();
         this.closeModal();
         this.fit();
         this.updateStatus("loaded " + EditorState.layout.length + " blocks");
      }

      // ---- status -----------------------------------------------------------

      private function updateStatus(param1:String = null) : void
      {
         if(this.statusLeft == null)
         {
            return;
         }
         if(param1 != null)
         {
            this.statusLeft.text = PixelText.fit(param1,330,1);
         }
         else if(EditorState.layout.length > 0 && this.groundUnder(EditorState.startX,EditorState.startY) == null)
         {
            this.statusLeft.text = PixelText.fit("NO GROUND UNDER THE BALL -- PLAY drops it over a block",330,1);
         }
         else
         {
            this.statusLeft.text = PixelText.fit(this.describe(),330,1);
         }
         var right:String = EditorState.layout.length + " BLOCKS  SNAP " + (this.snap ? "ON" : "OFF");
         var room:Number = W - 8 - PixelText.measure(this.statusLeft.text,1) - 10;
         if(PixelText.measure(right,1) > room)
         {
            right = EditorState.layout.length + " BLOCKS";
         }
         this.statusRight.text = right;
         if(this.statusHint != null)
         {
            this.statusLeft.y = STATUS_Y + 4;
            this.refreshHint();
         }
      }

      private function describe() : String
      {
         var e:Object = this.view == null || this.sel >= this.view.length ? null : this.view[this.sel];
         if(e == null)
         {
            return "PLACE -- click the level";
         }
         if(e.special != null)
         {
            if(e.special == "start")
            {
               if(EditorState.layout.length > 0 && this.groundUnder(EditorState.startX,EditorState.startY) == null)
               {
                  return "BALL START -- nothing under it: the ball would fall; put it above a platform";
               }
               return "BALL START -- click the level to put the ball there";
            }
            return "EXIT -- click the level to put the goal there";
         }
         var b:Object = EditorBlocks.ALL[int(e.block)];
         return "PLACE " + String(b.n) + "   " + String(CAT_NAMES[int(e.cat)]) + "   " + this.sizeOf(int(e.block)) + "   " + String(CAT_HINTS[int(e.cat)]);
      }

      /** "200x20, stands still" -- measured from the block's own art. */
      private function sizeOf(param1:int) : String
      {
         var b:Object = EditorBlocks.ALL[param1];
         var key:String = b.l + ":" + b.n;
         if(this.sizes[key] != null)
         {
            return String(this.sizes[key]);
         }
         var clip:MovieClip = ArtFactory.take(int(b.l),String(b.n));
         var out:String = "";
         if(clip != null)
         {
            try
            {
               var r:Rectangle = clip.getBounds(clip);
               out = Math.round(r.width) + "x" + Math.round(r.height) + " " + String(b.t);
            }
            catch(e:Error)
            {
               out = String(b.t);
            }
            ArtFactory.put(int(b.l),String(b.n),clip);
         }
         this.sizes[key] = out;
         return out;
      }

      // ---- opening and closing ---------------------------------------------

      private function onAdded(param1:Event) : void
      {
         this.open = true;
         addEventListener(Event.ENTER_FRAME,this.onFrame);
         this.stageRef = stage;
         this.mute(true);
         if(this.stageRef != null)
         {
            this.stageRef.addEventListener(KeyboardEvent.KEY_DOWN,this.onKeyDown);
            this.stageRef.addEventListener(KeyboardEvent.KEY_UP,this.onKeyUp);
            this.stageRef.addEventListener(MouseEvent.MOUSE_UP,this.onStageUp);
            this.stageRef.addEventListener(MouseEvent.MOUSE_MOVE,this.onStageMove);
            this.stageRef.showDefaultContextMenu = false;
         }
         this.fit();
      }

      private function onRemoved(param1:Event) : void
      {
         this.open = false;
         removeEventListener(Event.ENTER_FRAME,this.onFrame);
         this.unhook();
      }

      /**
       * Let go of the stage.  It has to be the reference kept from when we
       * were added: by the time REMOVED_FROM_STAGE arrives the stage is
       * already gone from this object, and the listeners would stay on it and
       * answer the game's keys.
       */
      /** Something is laid over the editor -- a board, the library -- and the
       *  keys and the mouse belong to it, not to the level underneath. */
      private function overlayOpen() : Boolean
      {
         return this.getChildByName("editorRanks") != null || this.getChildByName("levelsScreen") != null;
      }

      private function unhook() : void
      {
         if(this.stageRef != null)
         {
            this.stageRef.removeEventListener(KeyboardEvent.KEY_DOWN,this.onKeyDown);
            this.stageRef.removeEventListener(KeyboardEvent.KEY_UP,this.onKeyUp);
            this.stageRef.removeEventListener(MouseEvent.MOUSE_UP,this.onStageUp);
            this.stageRef.removeEventListener(MouseEvent.MOUSE_MOVE,this.onStageMove);
            this.stageRef.showDefaultContextMenu = true;
            try
            {
               if(this.stageRef.focus is TextField)
               {
                  this.stageRef.focus = null;
               }
            }
            catch(e:Error)
            {
            }
            this.stageRef = null;
         }
         this.mute(false);
      }

      /** Silence while the editor is open: the palette's blocks have their own sounds. */
      private function mute(param1:Boolean) : void
      {
         try
         {
            if(param1)
            {
               SoundMixer.stopAll();
               SoundMixer.soundTransform = new SoundTransform(0,0);
            }
            else
            {
               SoundMixer.soundTransform = new SoundTransform(1,0);
            }
         }
         catch(e:Error)
         {
         }
      }

      private function play() : void
      {
         this.saveCurrent();
         EditorState.save();
         if(EditorState.layout.length == 0)
         {
            this.updateStatus("nothing built yet -- pick a block and click the level");
            return;
         }
         if(!EditorState.startSet)
         {
            EditorState.suggestStart();
            EditorState.save();
         }
         this.fixStart();
         Preloader.startLevelNum = EditorState.LEVEL_ID;
         this.unhook();
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
         this.preloader.gotoAndStop("game");
      }

      /** The board for this level, in place of the editor. */
      /** The board for this level, laid over the editor rather than in
       *  place of it, so closing it leaves the level as it was -- zoom,
       *  selection and all. */
      private function openRanks() : void
      {
         if(this.getChildByName("editorRanks") != null)
         {
            return;
         }
         EditorState.save();
         Replay.stopWatching();
         var pre:Preloader = this.preloader;
         var code:String = EditorState.toCode();
         var rec:Object = this.levelId == null ? null : Levels.get(this.levelId);
         var screen:RanksScreen = new RanksScreen(Published.levelKey(),function(param1:Array):void
         {
            // watching is a playtest: the level rebuilds from the code the run
            // carries, and every ball picked runs its recorded path
            if(param1 == null || param1.length == 0)
            {
               return;
            }
            Replay.watchEntry(param1[0]);
            Replay.startGhosts(param1);
            Preloader.startLevelNum = EditorState.LEVEL_ID;
            pre.gotoAndStop("game");
         },function():void
         {
            if(screen.parent != null)
            {
               screen.parent.removeChild(screen);
            }
         },"EDITOR -- ESC BACK TO THE LEVEL",function(param1:Object):void
         {
            // racing is a playtest with someone else's ball in it
            Replay.stopWatching();
            Replay.stopGhosts();
            Replay.setLevelCode(String(param1.code));
            Replay.startGhosts([param1]);
            Replay.racing = true;
            Preloader.startLevelNum = EditorState.LEVEL_ID;
            pre.gotoAndStop("game");
         },rec == null ? "" : String(rec.name));
         screen.name = "editorRanks";
         addChild(screen);
      }

      private function exit() : void
      {
         this.saveCurrent();
         EditorState.save();
         this.unhook();
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
      }

      // ---- whether the palette is showing ----------------------------------

      private function setPaletteOpen(param1:Boolean) : void
      {
         var open:Boolean = !param1;
         this.palette.visible = open;
         this.canvasX = open ? PAL_W + 2 : 2;
         this.canvasW = W - this.canvasX - 2;
         this.maskShape.graphics.clear();
         this.maskShape.graphics.beginFill(Skin.of(0x000000));
         this.maskShape.graphics.drawRect(this.canvasX,this.canvasY,this.canvasW,this.canvasH);
         this.maskShape.graphics.endFill();
         this.updateCamera();
      }

      // ---- small stuff ------------------------------------------------------

      private function swallow(param1:KeyboardEvent) : void
      {
         try
         {
            param1.preventDefault();
         }
         catch(e:Error)
         {
         }
      }

      private function buttonOf(param1:MouseEvent) : int
      {
         try
         {
            return int(param1.buttonIndex);
         }
         catch(e:Error)
         {
            return 0;
         }
      }

      private function marker(param1:uint, param2:String) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         g.graphics.lineStyle(1,param1,1);
         g.graphics.drawCircle(0,0,9);
         s.addChild(g);
         var cross:Shape = new Shape();
         cross.graphics.beginFill(param1,0.35);
         cross.graphics.drawCircle(0,0,9);
         cross.graphics.endFill();
         s.addChildAt(cross,0);
         var l:PixLabel = new PixLabel(param2,1,param1,PixLabel.CENTER);
         l.x = 0;
         l.y = -3;
         s.addChild(l);
         return s;
      }
   }
}
