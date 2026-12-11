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
      private static const TITLE_H:int = 42;
      private static const PLATE_Y:int = 44;
      private static const ROW_Y:int = 68;
      private static const ROW_H:int = 22;
      private static const BUTTON_Y:int = 352;
      private static const BUTTON_H:int = 26;

      private var hostWatch:Function;
      private var hostRace:Function;
      private var hostClose:Function;
      private var runsNow:Array = [];
      private var picked:Object = {};
      private var noteText:String = "";
      private var levelName:String = "";
      private var code:String = "";
      private var rows:Sprite;
      private var status:PixLabel;
      private static const STATUS_Y:Number = 296;
      private var busy:Boolean = false;
      private var wipeArmed:Boolean = false;
      private var wipeButton:Sprite;

      /**
       * `code` is the level to read; `onWatch` is handed the runs picked, as an
       * array of decoded runs, and decides what watching them means; `onClose`
       * is where CLOSE goes; `onRace` is handed one decoded run to race.  The
       * screen itself knows nothing about where it was opened from, which is
       * what lets the editor and a paused run share it.
       */
      public function RanksScreen(param1:String, param2:Function, param3:Function, param4:String = "", param5:Function = null, param6:String = "")
      {
         super();
         this.code = param1;
         this.levelName = param6 == null ? "" : param6;
         this.hostWatch = param2;
         this.hostClose = param3;
         this.hostRace = param5;
         this.noteText = param4 == null ? "" : param4;
         this.draw();
         this.reload();
      }

      private function draw() : void
      {
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,0,0,W,H,Skin.SKY);
         Skin.rect(bg.graphics,0,0,W,TITLE_H - 2,Skin.PAPER);
         Skin.rule(bg.graphics,0,TITLE_H - 2,W,Skin.INK,2);
         addChild(bg);

         // the runs sit on paper, the way the pause screen sits on the level
         var paper:Shape = new Shape();
         Skin.plate(paper.graphics,4,PLATE_Y,W - 8,H - PLATE_Y - 8,14);
         addChild(paper);

         var title:PixLabel = new PixLabel("FASTEST RUNS",2,Skin.INK);
         title.x = 14;
         title.y = 0;
         title.centreIn(TITLE_H - 2);
         addChild(title);

         var me:String = Profile.hasName() ? Profile.filedName().toUpperCase() : "NO NAME -- SET ONE ON THE MENU";
         var who:PixLabel = new PixLabel(PixelText.fit(this.noteText.length > 0 ? this.noteText : "YOU ARE " + me,330,1),1,Skin.MUTED,PixLabel.RIGHT);
         who.x = W - 14;
         who.y = 0;
         who.centreIn(TITLE_H - 2);
         addChild(who);

         // the line says which level this is in the words people use: its name
         // and, if it has been published, its number -- not its code, which is
         // a wall of letters nobody reads
         var named:String = this.levelName.toUpperCase();
         var line:String;
         if(/^[0-9]+$/.test(this.code))
         {
            line = (named.length > 0 ? named + "   " : "") + "ID " + this.code;
         }
         else
         {
            line = (named.length > 0 ? named : "THIS LEVEL") + "   NOT PUBLISHED YET";
         }
         var codeLine:PixLabel = new PixLabel(PixelText.fit(line,480,1),1,Skin.MUTED);
         codeLine.name = "rankLevel";
         codeLine.x = 18;
         codeLine.y = PLATE_Y + 5;
         addChild(codeLine);

         var rule:Shape = new Shape();
         Skin.rule(rule.graphics,16,PLATE_Y + 22,W - 32,Skin.INK,1);
         addChild(rule);

         this.rows = new Sprite();
         this.rows.name = "rankRows";
         addChild(this.rows);

         this.status = this.makeStatus("");

         this.button("refresh",14,BUTTON_Y,104,BUTTON_H,"REFRESH",0x1E2A33);
         this.wipeButton = this.button("wipe",124,BUTTON_Y,146,BUTTON_H,"WIPE MY RUNS",0x3A1E1E);
         this.button("many",276,BUTTON_Y,160,BUTTON_H,"WATCH PICKED (0)",0x1B5B7A);
         this.button("close",442,BUTTON_Y,94,BUTTON_H,"CLOSE",0x1E2A33);
      }

      /** The line under the list, and the one thing on it that changes. */
      public function makeStatus(param1:String) : PixLabel
      {
         var label:PixLabel = new PixLabel(PixelText.fit(param1,506,1),1,Skin.MUTED);
         label.name = "rankStatus";
         label.x = 18;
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
         Skin.chip(g.graphics,param4,param5,Skin.of(param7),3);
         s.addChild(g);
         var l:PixLabel = new PixLabel(param6,1,Skin.ink(0xE8EEF2),PixLabel.CENTER);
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

      /** How many rows are picked, and the button that says so. */
      private function pickedCount() : int
      {
         var n:int = 0;
         for(var key:String in this.picked)
         {
            if(this.picked[key])
            {
               n++;
            }
         }
         return n;
      }

      private function refreshPicked() : void
      {
         this.label("many","WATCH PICKED (" + this.pickedCount() + ")",this.pickedCount() > 0 ? 0xE8EEF2 : 0x7F8F9C,80);
      }

      private function show(param1:Array) : void
      {
         this.runsNow = param1 == null ? [] : param1;
         this.clearRows();
         this.refreshPicked();
         if(this.runsNow.length == 0)
         {
            this.setStatus("NOBODY HAS FINISHED THIS LEVEL YET");
            return;
         }
         var mine:String = Profile.hasName() ? Profile.getName() : "";
         this.setStatus(PixelText.fit(this.runsNow.length + " RUN" + (this.runsNow.length == 1 ? "" : "S") + " -- CLICK A ROW TO PICK IT, WATCH TO SEE IT, RACE TO RUN AGAINST IT",W - 16,1));
         // the board arrives sorted fastest first, and equal times are ordered
         // by who set them first: a row that shares its time with another one
         // carries the same rank, marked so nobody reads it as a placing
         var i:int = 0;
         var lastTime:int = -1;
         var lastRank:int = 0;
         while(i < this.runsNow.length && i < ROWS)
         {
            var run:Object = this.runsNow[i];
            var ms:int = int(run.time_ms);
            var rank:int = i > 0 && ms == lastTime ? lastRank : i + 1;
            var tied:Boolean = i > 0 && ms == lastTime;
            if(!tied && i + 1 < this.runsNow.length && int(this.runsNow[i + 1].time_ms) == ms)
            {
               tied = true;
            }
            this.row(i,int(run.id),String(run.name),ms,String(run.name) == mine,rank,tied);
            lastTime = ms;
            lastRank = rank;
            i++;
         }
      }

      private function row(param1:int, param2:int, param3:String, param4:int, param5:Boolean, param6:int = 0, param7:Boolean = false) : void
      {
         var y:Number = ROW_Y + param1 * ROW_H;
         var tall:Number = ROW_H - 2;
         var on:Boolean = Boolean(this.picked[param2]);

         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,14,y,W - 28,tall,on ? Skin.PICK : (param5 ? Skin.MINE : (param1 % 2 == 0 ? Skin.PAPER : Skin.ROW_ALT)));
         this.rows.addChild(bg);

         // the row itself is the picker: click anywhere on it to add the run
         var pick:Sprite = new Sprite();
         pick.graphics.beginFill(0xFFFFFF,0.001);
         pick.graphics.drawRect(14,y,330,tall);
         pick.graphics.endFill();
         pick.x = 0;
         pick.y = 0;
         pick.name = "pick:" + param2;
         pick.buttonMode = true;
         pick.addEventListener(MouseEvent.CLICK,this.onButton);
         this.rows.addChild(pick);

         if(on)
         {
            var tick:PixLabel = new PixLabel("+",1,Skin.ink(0x1B5FA8));
            tick.x = 20;
            tick.y = y;
            tick.centreIn(tall);
            tick.name = "tick";
            this.rows.addChild(tick);
         }

         var rank:PixLabel = new PixLabel((param7 ? "=" : "") + String(param6 > 0 ? param6 : param1 + 1),1,param7 ? Skin.ink(0xC08A2E) : Skin.MUTED,PixLabel.RIGHT);
         rank.x = 44;
         rank.y = y;
         rank.centreIn(tall);
         this.rows.addChild(rank);

         var name:PixLabel = new PixLabel(PixelText.fit(param3.toUpperCase(),180,1),1,Skin.INK);
         name.x = 52;
         name.y = y;
         name.centreIn(tall);
         this.rows.addChild(name);

         var time:PixLabel = new PixLabel(Replay.clock(param4),1,Skin.INK,PixLabel.RIGHT);
         time.x = 344;
         time.y = y;
         time.centreIn(tall);
         this.rows.addChild(time);

         this.rowButton("watch:" + param2,"WATCH",352,y + 2,66,0x1B5B7A);
         this.rowButton("race:" + param2,"RACE",424,y + 2,58,0x3A2E1E);
      }

      private function rowButton(param1:String, param2:String, param3:Number, param4:Number, param5:Number, param6:uint) : void
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param5,16,Skin.of(param6),3);
         s.addChild(g);
         var l:PixLabel = new PixLabel(param2,1,Skin.INK,PixLabel.CENTER);
         l.x = Math.round(param5 / 2);
         l.centreIn(16);
         l.name = "label";
         s.addChild(l);
         s.x = param3;
         s.y = param4;
         s.name = param1;
         s.buttonMode = true;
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
         if(id.indexOf("pick:") == 0)
         {
            var key:int = int(id.substr(5));
            this.picked[key] = this.picked[key] ? false : true;
            this.show(this.runsNow);
            return;
         }
         if(id.indexOf("watch:") == 0)
         {
            this.fetch([int(id.substr(6))]);
            return;
         }
         if(id.indexOf("race:") == 0)
         {
            this.fetch([int(id.substr(5))],true);
            return;
         }
         if(id == "many")
         {
            var list:Array = [];
            for(var k:String in this.picked)
            {
               if(this.picked[k])
               {
                  list.push(int(k));
               }
            }
            if(list.length == 0)
            {
               this.setStatus("CLICK A ROW TO PICK IT -- PICK TWO AND THEY RACE EACH OTHER");
               return;
            }
            this.fetch(list);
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
      private function label(param1:String, param2:String, param3:uint, param4:Number = 60) : void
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
         var fresh:PixLabel = new PixLabel(PixelText.fit(param2.toUpperCase(),100,1),1,Skin.ink(param3),PixLabel.CENTER);
         fresh.x = param4;
         fresh.y = 0;
         fresh.centreIn(BUTTON_H);
         fresh.name = "label";
         s.addChild(fresh);
      }

      /**
       * One run or several: each replay is fetched, decoded into a run, and
       * the lot handed over -- to be watched together or raced against.
       */
      private function fetch(param1:Array, param2:Boolean = false) : void
      {
         if(this.busy)
         {
            return;
         }
         this.busy = true;
         this.setStatus(param1.length > 0 ? "FETCHING " + param1.length + " REPLAY" + (param1.length == 1 ? "" : "S") + "..." : "NOTHING PICKED");
         var self:RanksScreen = this;
         var code:String = this.code;
         var entries:Array = [];
         var at:int = 0;
         var next:Function = function():void
         {
            if(at >= param1.length)
            {
               self.busy = false;
               if(entries.length == 0)
               {
                  self.setStatus("COULD NOT FETCH THAT REPLAY");
                  return;
               }
               if(param2 && entries.length > 0 && self.hostRace != null)
               {
                  self.hostRace(entries[0]);
                  return;
               }
               self.hostWatch(entries);
               return;
            }
            var id:int = int(param1[at]);
            at++;
            Board.run(id,function(param1:Boolean, param2:Object):void
            {
               if(!param1 || param2 == null)
               {
                  next();
                  return;
               }
               var spacing:int = param2.sample_ms == null ? 100 : int(param2.sample_ms);
               var level:String = String(param2.level == null ? code : param2.level);
               var e:Object = Replay.entry(String(param2.replay == null ? "" : param2.replay),String(param2.name == null ? "?" : param2.name),int(param2.time_ms),spacing);
               if(e != null)
               {
                  // a run carries the level it was made on; an older one does
                  // not, so it is shown on the level the row was filed under
                  if(String(e.code).length == 0)
                  {
                     e.code = level;
                  }
                  entries.push(e);
               }
               next();
            });
         };
         next();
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
