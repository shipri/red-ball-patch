package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.MouseEvent;

   /**
    * The board for the level in the editor: who is fastest, and a way to watch
    * any of them.
    *
    * Runs are filed under the level's text code, so this screen asks the
    * worker for that code's top runs; WATCH pulls the run's replay, puts the
    * level back into the editor, and plays the ball along the recorded path --
    * the level rebuilding itself from the same code the row was filed under.
    */
   public class RanksScreen extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;
      private static const ROWS:int = 10;
      private static const ROW_Y:int = 52;
      private static const ROW_H:int = 22;

      private var hostWatch:Function;
      private var hostClose:Function;
      private var noteText:String = "";
      private var code:String = "";
      private var rows:Sprite;
      private var status:PixLabel;
      private static const STATUS_Y:Number = 320;
      private var busy:Boolean = false;
      private var wipeArmed:Boolean = false;
      private var wipeButton:Sprite;

      /**
       * `code` is the level to read; `onWatch` is handed a run's path as
       * (path, name, time_ms) and decides what playing it back means; `onClose`
       * is where CLOSE goes.  The screen itself knows nothing about where it
       * was opened from, which is what lets the editor and a paused run share
       * it.
       */
      public function RanksScreen(param1:String, param2:Function, param3:Function, param4:String = "")
      {
         super();
         this.code = param1;
         this.hostWatch = param2;
         this.hostClose = param3;
         this.noteText = param4 == null ? "" : param4;
         this.draw();
         this.reload();
      }

      private function draw() : void
      {
         var bg:Shape = new Shape();
         bg.graphics.beginFill(0x0A0E12);
         bg.graphics.drawRect(0,0,W,H);
         bg.graphics.endFill();
         bg.graphics.beginFill(0x121A21);
         bg.graphics.drawRect(0,0,W,34);
         bg.graphics.endFill();
         bg.graphics.beginFill(0x22303C);
         bg.graphics.drawRect(0,33,W,1);
         bg.graphics.endFill();
         addChild(bg);

         var title:PixLabel = new PixLabel("FASTEST RUNS",1,0xF2F6F8);
         title.x = 8;
         title.y = 13;
         addChild(title);

         var me:String = Profile.hasName() ? Profile.filedName().toUpperCase() : "UNSET -- NAME ON THE MENU";
         var who:PixLabel = new PixLabel(PixelText.fit(this.noteText.length > 0 ? this.noteText : "YOU ARE " + me,200,1),1,0x7F8F9C);
         who.x = 130;
         who.y = 13;
         addChild(who);

         var codeLine:PixLabel = new PixLabel(PixelText.fit("LEVEL " + this.code.toUpperCase(),W - 16,1),1,0x4F6A7A);
         codeLine.x = 8;
         codeLine.y = 38;
         addChild(codeLine);

         this.rows = new Sprite();
         this.rows.name = "rankRows";
         addChild(this.rows);

         this.status = this.makeStatus("");

         this.button("refresh",8,368,90,20,"REFRESH",0x1E2A33);
         this.wipeButton = this.button("wipe",106,368,120,20,"WIPE MY RUNS",0x3A1E1E);
         this.button("close",W - 98,368,90,20,"CLOSE",0x1E2A33);
      }

      /** The line under the list, and the one thing on it that changes. */
      public function makeStatus(param1:String) : PixLabel
      {
         var label:PixLabel = new PixLabel(param1,1,0xFFC24A);
         label.name = "rankStatus";
         label.x = 8;
         label.y = STATUS_Y;
         addChild(label);
         return label;
      }

      /**
       * Saying something new means a new label: a pixel label is drawn once,
       * from the text it was made with, so it is replaced rather than
       * re-lettered.
       */
      public function setStatus(param1:String) : void
      {
         if(this.status != null)
         {
            if(this.status.parent != null)
            {
               this.status.parent.removeChild(this.status);
            }
            this.status = null;
         }
         this.status = this.makeStatus(param1);
      }

      private function button(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         g.graphics.beginFill(param7);
         g.graphics.drawRect(0,0,param4,param5);
         g.graphics.endFill();
         g.graphics.beginFill(0xFFFFFF,0.06);
         g.graphics.drawRect(0,0,param4,1);
         g.graphics.endFill();
         s.addChild(g);
         var l:PixLabel = new PixLabel(param6,1,0xE8EEF2,PixLabel.CENTER);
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

      private function reload() : void
      {
         if(this.busy)
         {
            return;
         }
         this.busy = true;
         this.wipeArmed = false;
         this.clearRows();
         this.setStatus("ASKING THE BOARD...");
         // the answer arrives somewhere else, so the screen is named here
         var self:RanksScreen = this;
         Board.top(this.code,ROWS,function(param1:Boolean, param2:Array, param3:String):void
         {
            self.busy = false;
            if(!param1)
            {
               // the address is part of the message: a wrong one is the first
               // thing to rule out when nothing comes back
               self.setStatus(PixelText.fit("NO ANSWER FROM " + Board.hostName().toUpperCase() + " -- " + (param3 == null || param3.length == 0 ? "NOTHING CAME BACK" : param3.toUpperCase()),W - 16,1));
               return;
            }
            self.show(param2);
         });
      }

      private function clearRows() : void
      {
         while(this.rows.numChildren > 0)
         {
            this.rows.removeChildAt(0);
         }
      }

      private function show(param1:Array) : void
      {
         this.clearRows();
         if(param1 == null || param1.length == 0)
         {
            this.setStatus("NOBODY HAS FINISHED THIS LEVEL YET");
            return;
         }
         var mine:String = Profile.hasName() ? Profile.getName() : "";
         this.setStatus(PixelText.fit(param1.length + " RUN" + (param1.length == 1 ? "" : "S") + " ON THE BOARD -- CLICK WATCH TO SEE ONE",W - 16,1));
         var i:int = 0;
         while(i < param1.length && i < ROWS)
         {
            var run:Object = param1[i];
            this.row(i,int(run.id),String(run.name),int(run.time_ms),String(run.name) == mine);
            i++;
         }
      }

      private function row(param1:int, param2:int, param3:String, param4:int, param5:Boolean) : void
      {
         var y:Number = ROW_Y + param1 * ROW_H;
         var bg:Shape = new Shape();
         bg.graphics.beginFill(param5 ? 0x14251F : (param1 % 2 == 0 ? 0x121A21 : 0x0E151B));
         bg.graphics.drawRect(6,y,W - 12,ROW_H - 2);
         bg.graphics.endFill();
         this.rows.addChild(bg);

         var rank:PixLabel = new PixLabel(String(param1 + 1),1,param5 ? 0x9BE86A : 0x7F8F9C,PixLabel.RIGHT);
         rank.x = 26;
         rank.y = y + 6;
         this.rows.addChild(rank);

         var name:PixLabel = new PixLabel(PixelText.fit(param3,180,1),1,param5 ? 0xE8F6EC : 0xE0E6EC);
         name.x = 36;
         name.y = y + 6;
         this.rows.addChild(name);

         var time:PixLabel = new PixLabel(Replay.clock(param4),1,0x9FC7D8,PixLabel.RIGHT);
         time.x = 340;
         time.y = y + 6;
         this.rows.addChild(time);

         var watch:Sprite = new Sprite();
         var g:Shape = new Shape();
         g.graphics.beginFill(0x1B5B7A);
         g.graphics.drawRect(0,0,56,16);
         g.graphics.endFill();
         watch.addChild(g);
         var wl:PixLabel = new PixLabel("WATCH",1,0xE8EEF2,PixLabel.CENTER);
         wl.x = 28;
         wl.y = 5;
         watch.addChild(wl);
         watch.x = 392;
         watch.y = y + 2;
         watch.name = "watch:" + param2;
         watch.buttonMode = true;
         watch.mouseChildren = false;
         watch.addEventListener(MouseEvent.CLICK,this.onButton);
         this.rows.addChild(watch);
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
         if(id == "refresh")
         {
            this.reload();
            return;
         }
         if(id == "wipe")
         {
            this.wipe();
            return;
         }
         if(id.indexOf("watch:") == 0)
         {
            this.watch(int(id.substr(6)));
         }
      }

      /** The button says what it will do, then does it; two clicks, no modal. */
      private function wipe() : void
      {
         if(this.busy)
         {
            return;
         }
         if(!Profile.hasName())
         {
            this.setStatus("SET A NAME ON THE MENU FIRST -- A WIPE GOES BY NAME");
            return;
         }
         if(!this.wipeArmed)
         {
            this.wipeArmed = true;
            this.label("wipe","DELETE YOUR RUNS HERE? CLICK AGAIN",0xFF9A8B);
            this.setStatus("THIS REMOVES YOUR RUNS ON THIS LEVEL AND YOUR TIME HERE -- CLICK AGAIN TO DO IT");
            return;
         }
         this.wipeArmed = false;
         this.busy = true;
         this.setStatus("WIPING...");
         var self:RanksScreen = this;
         var code:String = this.code;
         Board.wipe(code,Profile.getName(),function(param1:Boolean, param2:Object):void
         {
            self.busy = false;
            self.label("wipe","WIPE MY RUNS",0xE8EEF2);
            if(!param1 || param2 == null)
            {
               self.setStatus("COULD NOT WIPE: " + (param2 == null || param2.error == null ? "no answer" : String(param2.error)));
               return;
            }
            Records.clear(code);
            self.setStatus("WIPED " + int(param2.deleted) + " OF YOUR RUNS HERE, AND YOUR TIME ON THIS MACHINE");
            self.reload();
         });
      }

      /** Re-letter a button by giving it a new label. */
      private function label(param1:String, param2:String, param3:uint) : void
      {
         var s:Sprite = this.getChildByName(param1) as Sprite;
         if(s == null)
         {
            return;
         }
         var old:PixLabel = s.getChildByName("label") as PixLabel;
         if(old != null)
         {
            s.removeChild(old);
         }
         var fresh:PixLabel = new PixLabel(PixelText.fit(param2.toUpperCase(),100,1),1,param3,PixLabel.CENTER);
         fresh.x = 60;
         fresh.y = 7;
         fresh.name = "label";
         s.addChild(fresh);
      }

      private function watch(param1:int) : void
      {
         if(this.busy)
         {
            return;
         }
         this.busy = true;
         this.setStatus("FETCHING THE REPLAY...");
         var self:RanksScreen = this;
         var code:String = this.code;
         Board.run(param1,function(param1:Boolean, param2:Object):void
         {
            self.busy = false;
            if(!param1 || param2 == null)
            {
               self.setStatus("COULD NOT FETCH THAT REPLAY");
               return;
            }
            var path:Array = Replay.decode(String(param2.replay == null ? "" : param2.replay));
            if(path == null)
            {
               self.setStatus("THAT REPLAY IS EMPTY");
               return;
            }
            var why:String = EditorState.fromCode(String(param2.level == null ? code : param2.level));
            if(why != null)
            {
               self.setStatus(PixelText.fit("THAT LEVEL WILL NOT LOAD: " + why.toUpperCase(),W - 16,1));
               return;
            }
            EditorState.save();
            var spacing:int = param2.sample_ms == null ? 100 : int(param2.sample_ms);
            self.hostWatch(path,String(param2.name == null ? "?" : param2.name),int(param2.time_ms),spacing);
         });
      }

      private function close() : void
      {
         Replay.stopWatching();
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
         this.hostClose();
      }
   }
}
