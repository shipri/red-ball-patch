package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.MouseEvent;

   /**
    * The levels this player has opened: play one again, look at its board, or
    * take it off the list.
    *
    * A level is its code, so this list is only codes: PLAY rebuilds the level
    * from the code, BOARD opens the same board the editor opens, and DELETE
    * takes two clicks -- the first arms the button, the second does it.
    */
   public class PlayedScreen extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;
      private static const ROWS:int = 9;
      private static const ROW_H:int = 28;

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
         bg.graphics.beginFill(Skin.of(0x0A0E12));
         bg.graphics.drawRect(0,0,W,H);
         bg.graphics.endFill();
         bg.graphics.beginFill(Skin.of(0x121A21));
         bg.graphics.drawRect(0,0,W,34);
         bg.graphics.endFill();
         bg.graphics.beginFill(Skin.of(0x22303C));
         bg.graphics.drawRect(0,33,W,1);
         bg.graphics.endFill();
         addChild(bg);

         var paper:Shape = new Shape();
         Skin.plate(paper.graphics,4,38,W - 8,H - 46,14);
         addChild(paper);

         var title:PixLabel = new PixLabel("LEVELS YOU HAVE PLAYED",2,Skin.ink(0xF2F6F8));
         title.x = 8;
         title.y = 8;
         addChild(title);

         var hint:PixLabel = new PixLabel("PLAY IT AGAIN, OPEN ITS BOARD, OR TAKE IT OFF THE LIST",1,Skin.ink(0x7F8F9C));
         hint.x = 250;
         hint.y = 15;
         addChild(hint);

         this.rows = new Sprite();
         this.rows.name = "playedRows";
         addChild(this.rows);

         this.status = this.makeStatus("");
         this.button("close",W - 98,368,90,20,"CLOSE",0x1E2A33,"label");
      }

      private function makeStatus(param1:String) : PixLabel
      {
         var label:PixLabel = new PixLabel(param1,1,Skin.ink(0xFFC24A));
         label.name = "playedStatus";
         label.x = 8;
         label.y = 336;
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
         var l:PixLabel = new PixLabel(PixelText.fit(param6,param4 - 6,1),1,Skin.ink(0xE8EEF2),PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.y = Math.round((param5 - 7) / 2);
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
         var codes:Array = PlayedLevels.list();
         if(codes.length == 0)
         {
            this.setStatus("NOTHING YET -- MAKE A LEVEL IN THE EDITOR AND PLAY IT");
            return;
         }
         var i:int = 0;
         while(i < codes.length && i < ROWS)
         {
            this.row(i,String(codes[i]));
            i++;
         }
         var more:int = codes.length - ROWS;
         this.setStatus(String(codes.length) + " LEVEL" + (codes.length == 1 ? "" : "S") + (more > 0 ? " -- THE " + more + " OLDEST ARE NOT SHOWN" : ""));
      }

      private function row(param1:int, param2:String) : void
      {
         var y:Number = 44 + param1 * ROW_H;
         var bg:Shape = new Shape();
         bg.graphics.beginFill(param1 % 2 == 0 ? 0x121A21 : 0x0E151B);
         bg.graphics.drawRect(6,y,W - 12,ROW_H - 2);
         bg.graphics.endFill();
         this.rows.addChild(bg);

         var pb:int = Records.best(param2);
         var name:PixLabel = new PixLabel(PixelText.fit(param2.toUpperCase(),240,1),1,Skin.ink(0xE0E6EC));
         name.x = 14;
         name.y = y + 8;
         this.rows.addChild(name);

         var time:PixLabel = new PixLabel(pb > 0 ? Replay.clock(pb) : "--:--.---",1,pb > 0 ? 0x9FC7D8 : 0x4F6A7A,PixLabel.RIGHT);
         time.x = 320;
         time.y = y + 8;
         this.rows.addChild(time);

         this.chip("play:" + param2,332,y + 5,44,"PLAY",0x1B5B7A);
         this.chip("board:" + param2,382,y + 5,58,"BOARD",0x24313C);
         this.chip("del:" + param2,446,y + 5,54,this.isArmed(param2) ? "SURE?" : "DELETE",this.isArmed(param2) ? 0x7A2B25 : 0x3A1E1E);
      }

      private function isArmed(param1:String) : Boolean
      {
         return this.armed == param1;
      }

      private function chip(param1:String, param2:Number, param3:Number, param4:Number, param5:String, param6:uint) : void
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         g.graphics.beginFill(param6);
         g.graphics.drawRect(0,0,param4,18);
         g.graphics.endFill();
         s.addChild(g);
         var l:PixLabel = new PixLabel(PixelText.fit(param5,param4 - 4,1),1,Skin.ink(0xE8EEF2),PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.y = 6;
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
               this.setStatus(PixelText.fit("DELETE " + code.toUpperCase() + " FROM THIS LIST? CLICK AGAIN TO DO IT",W - 16,1));
               this.fill();
               return;
            }
            PlayedLevels.forget(code);
            this.armed = "";
            this.fill();
            this.setStatus(PixelText.fit(code.toUpperCase() + " IS OFF THE LIST -- THE LEVEL IS ITS CODE, SO NOTHING ELSE WENT",W - 16,1));
         }
      }

      /** Play it: the code is the level. */
      private function play(param1:String) : void
      {
         var why:String = EditorState.fromCode(param1);
         if(why != null)
         {
            this.setStatus(PixelText.fit("THAT LEVEL WILL NOT LOAD: " + why.toUpperCase(),W - 16,1));
            return;
         }
         EditorState.save();
         Replay.stopWatching();
         Preloader.startLevelNum = EditorState.LEVEL_ID;
         this.close();
         try
         {
            this.preloader.gotoAndStop("game");
         }
         catch(e:Error)
         {
         }
      }

      /** Its board, with the same replays the editor shows. */
      private function board(param1:String) : void
      {
         var pre:Preloader = this.preloader;
         var screen:RanksScreen = new RanksScreen(param1,function(param2:Array):void
         {
            if(param2 == null || param2.length == 0)
            {
               return;
            }
            Replay.watchEntry(param2[0]);
            Replay.startGhosts(param2);
            Preloader.startLevelNum = EditorState.LEVEL_ID;
            pre.gotoAndStop("game");
         },function():void
         {
            pre.openPlayedScreen();
         },"PLAYED LEVELS",function(param2:Object):void
         {
            Replay.stopWatching();
            Replay.stopGhosts();
            Replay.setLevelCode(String(param2.code));
            Replay.startGhosts([param2]);
            Replay.racing = true;
            Preloader.startLevelNum = EditorState.LEVEL_ID;
            pre.gotoAndStop("game");
         });
         this.close();
         pre.addChild(screen);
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
