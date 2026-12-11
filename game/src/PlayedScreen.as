package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.MouseEvent;

   /**
    * The levels this player has opened: play one again, look at its board, or
    * take it off the list.
    *
    * A row is a level -- its name, its number when it has been published, and
    * the best time kept for it.  PLAY rebuilds the level from the code it was
    * remembered with, BOARD opens the board its runs are filed on, and DELETE
    * takes two clicks: the first arms the button, the second does it.  The
    * game's own seventeen levels are not this list's business and cannot be
    * deleted from it.
    */
   public class PlayedScreen extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;
      private static const ROWS:int = 9;
      private static const ROW_H:int = 28;
      private static const TITLE_H:int = 42;
      private static const PLATE_Y:int = 44;
      private static const BUTTON_Y:int = 352;
      private static const BUTTON_H:int = 26;

      private var preloader:Preloader;
      private var rows:Sprite;
      private var status:PixLabel;
      private var armed:String = "";

      public function PlayedScreen(param1:Preloader)
      {
         super();
         this.preloader = param1;
         this.draw();
         this.fill();
      }

      private function draw() : void
      {
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,0,0,W,H,Skin.SKY);
         Skin.rect(bg.graphics,0,0,W,TITLE_H - 2,Skin.PAPER);
         Skin.rule(bg.graphics,0,TITLE_H - 2,W,Skin.INK,2);
         addChild(bg);

         var paper:Shape = new Shape();
         Skin.plate(paper.graphics,4,PLATE_Y,W - 8,H - PLATE_Y - 8,14);
         addChild(paper);

         var title:PixLabel = new PixLabel("LEVELS YOU HAVE PLAYED",2,Skin.INK);
         title.x = 14;
         title.y = 0;
         title.centreIn(TITLE_H - 2);
         addChild(title);

         var hint:PixLabel = new PixLabel(PixelText.fit("PLAY IT AGAIN, OPEN ITS BOARD, OR TAKE IT OFF THE LIST",232,1),1,Skin.MUTED,PixLabel.RIGHT);
         hint.x = W - 14;
         hint.y = 0;
         hint.centreIn(TITLE_H - 2);
         addChild(hint);

         this.rows = new Sprite();
         this.rows.name = "playedRows";
         addChild(this.rows);

         this.status = this.makeStatus("");

         this.button("close",442,BUTTON_Y,94,BUTTON_H,"CLOSE",0x1E2A33,"label");
      }

      private function makeStatus(param1:String) : PixLabel
      {
         var label:PixLabel = new PixLabel(PixelText.fit(param1,506,1),1,Skin.MUTED);
         label.name = "playedStatus";
         label.x = 18;
         label.y = 324;
         addChild(label);
         return label;
      }

      private function setStatus(param1:String) : void
      {
         if(this.status != null && this.status.parent != null)
         {
            this.status.parent.removeChild(this.status);
         }
         this.status = this.makeStatus(param1);
      }

      private function button(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint, param8:String) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param4,param5,Skin.of(param7),3);
         s.addChild(g);
         var l:PixLabel = new PixLabel(PixelText.fit(param6,param4 - 6,1),1,Skin.INK,PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.centreIn(param5);
         l.name = "label";
         s.addChild(l);
         s.x = param2;
         s.y = param3;
         s.name = param1;
         s.buttonMode = true;
         s.mouseChildren = false;
         s.addEventListener(MouseEvent.CLICK,this.onButton);
         addChild(s);
         return s;
      }

      private function fill() : void
      {
         while(this.rows.numChildren > 0)
         {
            this.rows.removeChildAt(0);
         }
         var list:Array = PlayedLevels.list();
         if(list.length == 0)
         {
            this.setStatus("NOTHING YET -- MAKE A LEVEL IN THE EDITOR AND PLAY IT");
            return;
         }
         var i:int = 0;
         while(i < list.length && i < ROWS)
         {
            this.row(i,list[i]);
            i++;
         }
         var more:int = list.length - ROWS;
         this.setStatus(String(list.length) + " LEVEL" + (list.length == 1 ? "" : "S") + (more > 0 ? " -- THE " + more + " OLDEST ARE NOT SHOWN" : ""));
      }

      private function row(param1:int, param2:Object) : void
      {
         var code:String = String(param2.code);
         var y:Number = PLATE_Y + 12 + param1 * ROW_H;
         var tall:Number = ROW_H - 4;
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,14,y,W - 28,tall,param1 % 2 == 0 ? Skin.PAPER : Skin.ROW_ALT);
         this.rows.addChild(bg);

         var name:PixLabel = new PixLabel(PixelText.fit(PlayedLevels.labelOf(param2),150,1),1,Skin.INK);
         name.x = 22;
         name.y = y;
         name.centreIn(tall);
         this.rows.addChild(name);

         // the number it was published as, if it has one: that is what people
         // pass around, so it is what the row says
         var id:String = String(param2.id);
         var tag:String = id.length > 0 ? "ID " + id : "LOCAL";
         var idLabel:PixLabel = new PixLabel(tag,1,Skin.MUTED);
         idLabel.x = 178;
         idLabel.y = y;
         idLabel.centreIn(tall);
         this.rows.addChild(idLabel);

         var pb:int = Records.best(code);
         var time:PixLabel = new PixLabel(pb > 0 ? Replay.clock(pb) : "--:--.---",1,pb > 0 ? Skin.INK : Skin.MUTED,PixLabel.RIGHT);
         time.x = 322;
         time.y = y;
         time.centreIn(tall);
         this.rows.addChild(time);

         this.chip("play:" + code,332,y + 5,52,"PLAY",0x1B5B7A);
         this.chip("board:" + code,390,y + 5,62,"BOARD",0x24313C);
         this.chip("del:" + code,458,y + 5,74,this.isArmed(code) ? "SURE?" : "DELETE",this.isArmed(code) ? 0x7A2B25 : 0x3A1E1E);
      }

      private function isArmed(param1:String) : Boolean
      {
         return this.armed == param1;
      }

      private function chip(param1:String, param2:Number, param3:Number, param4:Number, param5:String, param6:uint) : void
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param4,18,Skin.of(param6),3);
         s.addChild(g);
         var l:PixLabel = new PixLabel(PixelText.fit(param5,param4 - 10,1),1,Skin.INK,PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.centreIn(18);
         l.name = "label";
         s.addChild(l);
         s.x = param2;
         s.y = param3;
         s.name = param1;
         s.buttonMode = true;
         s.mouseChildren = false;
         s.addEventListener(MouseEvent.CLICK,this.onButton);
         this.rows.addChild(s);
      }

      private function onButton(param1:MouseEvent) : void
      {
         var s:Sprite = param1.currentTarget as Sprite;
         if(s == null)
         {
            return;
         }
         var id:String = s.name;
         if(id == "close")
         {
            this.close();
            return;
         }
         var at:int = id.indexOf(":");
         if(at < 0)
         {
            return;
         }
         var what:String = id.substr(0,at);
         var code:String = id.substr(at + 1);
         if(what == "play")
         {
            this.play(code);
            return;
         }
         if(what == "board")
         {
            this.board(code);
            return;
         }
         if(what == "del")
         {
            if(!this.isArmed(code))
            {
               this.armed = code;
               this.setStatus(PixelText.fit("TAKE " + PlayedLevels.labelOf(this.entryOf(code)) + " OFF THIS LIST? CLICK AGAIN TO DO IT",W - 16,1));
               this.fill();
               return;
            }
            PlayedLevels.forget(code);
            this.armed = "";
            this.fill();
            this.setStatus(PixelText.fit("TAKEN OFF THE LIST -- THE LEVEL IS ITS CODE, SO NOTHING ELSE WENT",W - 16,1));
         }
      }

      private function entryOf(param1:String) : Object
      {
         var list:Array = PlayedLevels.list();
         var i:int = 0;
         while(i < list.length)
         {
            if(String(list[i].code) == param1)
            {
               return list[i];
            }
            i++;
         }
         return null;
      }

      /** Play it: the code is the level, and its number comes with it. */
      private function play(param1:String) : void
      {
         var why:String = EditorState.fromCode(param1);
         if(why != null)
         {
            this.setStatus(PixelText.fit("THAT LEVEL WILL NOT LOAD: " + why.toUpperCase(),W - 16,1));
            return;
         }
         EditorState.save();
         var e:Object = this.entryOf(param1);
         this.remember(e);
         Replay.stopWatching();
         Preloader.startLevelNum = EditorState.LEVEL_ID;
         this.close();
         try
         {
            this.preloader.gotoAndStop("game");
         }
         catch(e2:Error)
         {
         }
      }

      /** Its board, with the same replays the editor shows. */
      private function board(param1:String) : void
      {
         var pre:Preloader = this.preloader;
         var e:Object = this.entryOf(param1);
         var label:String = PlayedLevels.labelOf(e);
         // a published level's runs are filed under its number, so that is
         // the board to ask for; the code is only how the level is rebuilt
         var key:String = e != null && String(e.id).length > 0 ? String(e.id) : param1;
         if(e == null || String(e.id).length == 0)
         {
            var local:Sprite = new LocalBoardScreen(label,key,"",function():void
            {
               pre.openPlayedScreen();
            });
            this.close();
            pre.addChild(local);
            return;
         }
         var screen:RanksScreen = new RanksScreen(key,function(param2:Array):void
         {
            if(param2 == null || param2.length == 0)
            {
               return;
            }
            if(EditorState.fromCode(param1) != null)
            {
               return;
            }
            this.remember(e);
            Replay.watchEntry(param2[0]);
            Replay.startGhosts(param2);
            Preloader.startLevelNum = EditorState.LEVEL_ID;
            pre.gotoAndStop("game");
         },function():void
         {
            pre.openPlayedScreen();
         },"PLAYED LEVELS",function(param2:Object):void
         {
            if(EditorState.fromCode(param1) != null)
            {
               return;
            }
            this.remember(e);
            Replay.stopWatching();
            Replay.stopGhosts();
            Replay.setLevelCode(String(param2.code));
            Replay.startGhosts([param2]);
            Replay.racing = true;
            Preloader.startLevelNum = EditorState.LEVEL_ID;
            pre.gotoAndStop("game");
         },label);
         this.close();
         pre.addChild(screen);
      }

      /** Say which level is loaded, and whether it has a board of its own. */
      private function remember(param1:Object) : void
      {
         if(param1 == null)
         {
            Published.none();
            return;
         }
         Published.playingId = String(param1.id == null ? "" : param1.id);
         Published.playingName = String(param1.name == null ? "" : param1.name);
         Published.playingLocalId = "";
         Published.playingMaker = "";
      }

      private function close() : void
      {
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
      }
   }
}
