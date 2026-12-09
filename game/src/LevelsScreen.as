package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.MouseEvent;

   /**
    * The levels kept on this computer, as a list you pick from.
    *
    * One row per level: what it is called, the number it was published as (or
    * LOCAL), the day it last changed, and EDIT and DELETE.  DELETE asks three
    * times -- it turns into SURE? and then REALLY? -- because there is nothing
    * behind it.  NEW starts a level that is not on the list until it is saved.
    *
    * The screen is opened from the menu, and also from inside the editor; in
    * the editor it hands the picked level back to the editor instead of
    * replacing it.
    */
   public class LevelsScreen extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;
      private static const ROWS:int = 7;
      private static const ROW_H:int = 32;
      private static const TITLE_H:int = 42;
      private static const PLATE_Y:int = 44;
      private static const BUTTON_Y:int = 352;
      private static const BUTTON_H:int = 26;

      private var preloader:Preloader;
      private var editor:EditorScreen;
      private var rows:Sprite;
      private var status:PixLabel;
      private var list:Array;
      private var armed:String = "";
      private var confirms:int = 0;
      private var byName:Boolean = false;
      private var bestReported:Boolean = false;
      private var chipReported:Boolean = false;

      public function LevelsScreen(param1:Preloader, param2:EditorScreen = null)
      {
         super();
         this.preloader = param1;
         this.editor = param2;
         this.draw();
         try
         {
            this.fill();
         }
         catch(e:Error)
         {
            // a row that cannot be drawn is a row, not a screen: say so in
            // the strip at the bottom and leave the buttons where they are
            Diag.fail("levels/fill",e);
            Diag.stack(e);
            this.setStatus("COULD NOT READ THE LIST: " + e.message);
         }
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

         var title:PixLabel = new PixLabel("YOUR LEVELS",2,Skin.INK);
         title.x = 14;
         title.y = 0;
         title.centreIn(TITLE_H - 2);
         addChild(title);

         var hint:PixLabel = new PixLabel(PixelText.fit("PICK ONE TO EDIT, OR START A NEW ONE",250,1),1,Skin.MUTED,PixLabel.RIGHT);
         hint.x = W - 14;
         hint.y = 0;
         hint.centreIn(TITLE_H - 2);
         addChild(hint);

         this.rows = new Sprite();
         this.rows.name = "levelRows";
         addChild(this.rows);

         this.status = this.makeStatus("");

         this.button("newLevel",14,BUTTON_Y,116,BUTTON_H,"NEW LEVEL",0x1B6B36);
         this.button("sort",136,BUTTON_Y,96,BUTTON_H,"NEWEST",0x24313C);
         this.button("close",442,BUTTON_Y,94,BUTTON_H,"CLOSE",0x1E2A33);
      }

      private function makeStatus(param1:String) : PixLabel
      {
         var label:PixLabel = new PixLabel(PixelText.fit(param1,506,1),1,Skin.MUTED);
         label.name = "levelsStatus";
         label.x = 18;
         label.y = 326;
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

      private function button(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param4,param5,Skin.of(param7),4);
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
         this.list = this.byName ? Levels.byName() : Levels.all();
         Diag.note("levels: " + this.list.length + " kept");
         this.probe();
         var sort:Sprite = this.getChildByName("sort") as Sprite;
         if(sort != null)
         {
            var sl:PixLabel = sort.getChildByName("label") as PixLabel;
            if(sl != null)
            {
               sl.text = this.byName ? "A-Z" : "NEWEST";
            }
         }
         if(this.list.length == 0)
         {
            this.setStatus("NOTHING SAVED YET -- NEW LEVEL STARTS ONE, SAVE IN THE EDITOR KEEPS IT");
            return;
         }
         var i:int = 0;
         var broken:int = 0;
         while(i < this.list.length && i < ROWS)
         {
            try
            {
               this.row(i,this.list[i]);
            }
            catch(rowErr:Error)
            {
               // A row that will not draw is a row, not a screen: the list
               // still has to open, because that is how the editor is reached.
               broken++;
               if(broken == 1)
               {
                  Diag.fail("levels/row",rowErr);
                  Diag.stack(rowErr);
               }
               try
               {
                  this.plainRow(i,this.list[i]);
               }
               catch(e2:Error)
               {
                  Diag.fail("levels/plainrow",e2);
               }
            }
            i++;
         }
         if(broken > 0)
         {
            this.setStatus(broken + " OF THESE COULD NOT SHOW ITS TIME -- THE LIST STILL WORKS");
         }
         var more:int = this.list.length - ROWS;
         this.setStatus(String(this.list.length) + " LEVEL" + (this.list.length == 1 ? "" : "S") + (more > 0 ? " -- " + more + " MORE, THE " + (this.byName ? "SORT" : "OLDEST") + " ONES ARE NOT SHOWN" : ""));
      }

      /**
       * Ask each helper a question before trusting it.
       *
       * `levels/fill: Error #1006` says a call hit something that is not a
       * function, and the row is made of four helpers that could be it.  One
       * line each in the diary names the guilty one instead of another round
       * of guessing.
       */
      private function probe() : void
      {
         try
         {
            var t0:Number = Records.bestLevel({"id":"probe","code":"probe","pub":""});
            Diag.note("probe: records " + t0);
         }
         catch(e0:Error)
         {
            Diag.fail("probe/records",e0);
         }
         try
         {
            var t1:String = Replay.clock(1234);
            Diag.note("probe: replay " + t1);
         }
         catch(e1:Error)
         {
            Diag.fail("probe/replay",e1);
         }
         try
         {
            var t2:String = Levels.whenText(new Date().getTime());
            Diag.note("probe: when " + t2);
         }
         catch(e2:Error)
         {
            Diag.fail("probe/when",e2);
         }
         try
         {
            this.chip("probe:chip",10,10,40,"T",0x1B6B36);
            Diag.note("probe: chip ok");
         }
         catch(e3:Error)
         {
            Diag.fail("probe/chip",e3);
         }
      }

      /** A row with no dates and no times: what the list needs, nothing more. */
      private function plainRow(param1:int, param2:Object) : void
      {
         var id:String = String(param2.id);
         var y:Number = PLATE_Y + 10 + param1 * ROW_H;
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,14,y,W - 28,ROW_H - 4,param1 % 2 == 0 ? Skin.PAPER : Skin.ROW_ALT);
         this.rows.addChild(bg);
         var name:PixLabel = new PixLabel(PixelText.fit(String(param2.name).toUpperCase(),260,1),1,Skin.INK);
         name.x = 22;
         name.y = y + 9;
         this.rows.addChild(name);
         var pub:String = String(param2.pub);
         var tag:PixLabel = new PixLabel(pub.length > 0 ? "ID " + pub : "LOCAL",1,Skin.MUTED);
         tag.x = 148;
         tag.y = y + 9;
         this.rows.addChild(tag);
         this.safeChip("edit:" + id,308,y + 6,62,"EDIT",0x1B6B36);
         this.safeChip("del:" + id,376,y + 6,74,this.armed == id ? "SURE?" : "DELETE",0x3A1E1E);
         this.safeChip("code:" + id,456,y + 6,70,"CODE",0x24313C);
      }

      private function row(param1:int, param2:Object) : void
      {
         var id:String = String(param2.id);
         var y:Number = PLATE_Y + 10 + param1 * ROW_H;
         var tall:Number = ROW_H - 4;
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,14,y,W - 28,tall,param1 % 2 == 0 ? Skin.PAPER : Skin.ROW_ALT);
         this.rows.addChild(bg);

         // two lines to a row: what the level is called and the number it
         // was published as, then the time you have on it and the day it
         // changed -- a personal best is the thing a player looks for here
         var name:PixLabel = new PixLabel(PixelText.fit(String(param2.name).toUpperCase(),120,1),1,Skin.INK);
         name.x = 22;
         name.y = y + 2;
         this.rows.addChild(name);

         var pub:String = String(param2.pub);
         var tag:String = pub.length > 0 ? "ID " + pub : "LOCAL";
         var idLabel:PixLabel = new PixLabel(tag,1,Skin.MUTED);
         idLabel.x = 148;
         idLabel.y = y + 2;
         this.rows.addChild(idLabel);

         var bestLine:String = "BEST --:--.---";
         var bestColour:uint = Skin.MUTED;
         try
         {
            var pb:int = Records.bestLevel(param2);
            if(pb > 0)
            {
               bestLine = "BEST " + Replay.clock(pb);
               bestColour = Skin.ink(0x9BE86A);
            }
         }
         catch(eBest:Error)
         {
            if(!this.bestReported)
            {
               this.bestReported = true;
               Diag.fail("levels/best",eBest);
            }
         }
         var pbLabel:PixLabel = new PixLabel(bestLine,1,bestColour);
         pbLabel.x = 22;
         pbLabel.y = y + 16;
         pbLabel.name = "best:" + id;
         this.rows.addChild(pbLabel);

         var whenLines:String = "?";
         try
         {
            whenLines = Levels.whenText(Number(param2.mod));
         }
         catch(eWhen:Error)
         {
            whenLines = "?";
         }
         var when:PixLabel = new PixLabel("SAVED " + whenLines,1,Skin.MUTED);
         when.x = 148;
         when.y = y + 16;
         when.name = "when:" + id;
         this.rows.addChild(when);

         var isArmed:Boolean = this.armed == id;
         this.safeChip("edit:" + id,308,y + 7,62,"EDIT",0x1B6B36);
         this.safeChip("del:" + id,376,y + 7,74,isArmed && this.confirms >= 2 ? "REALLY?" : isArmed ? "SURE?" : "DELETE",isArmed ? 0x7A2B25 : 0x3A1E1E);
         this.safeChip("code:" + id,456,y + 7,70,"CODE",0x24313C);
      }

      /** A chip that cannot take the row with it. */
      private function safeChip(param1:String, param2:Number, param3:Number, param4:Number, param5:String, param6:uint) : void
      {
         try
         {
            this.chip(param1,param2,param3,param4,param5,param6);
         }
         catch(e:Error)
         {
            if(!this.chipReported)
            {
               this.chipReported = true;
               Diag.fail("levels/chip",e);
            }
            // A row with no buttons is a row nobody can act on, so a chip that
            // will not draw is replaced by the plainest button that will.
            try
            {
               this.textButton(param1,param2,param3,param4,param5);
            }
            catch(e2:Error)
            {
            }
         }
      }

      /** The last resort for a button: a rectangle, a word, and a listener. */
      private function textButton(param1:String, param2:Number, param3:Number, param4:Number, param5:String) : void
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.rect(g.graphics,0,0,param4,20,Skin.BONE);
         s.addChild(g);
         var l:PixLabel = new PixLabel(PixelText.fit(param5,Math.max(param4 - 6,10),1),1,Skin.INK,PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.centreIn(20);
         s.addChild(l);
         s.x = param2;
         s.y = param3;
         s.name = param1;
         s.buttonMode = true;
         s.mouseChildren = false;
         s.addEventListener(MouseEvent.CLICK,this.onButton);
         this.rows.addChild(s);
      }

      private function chip(param1:String, param2:Number, param3:Number, param4:Number, param5:String, param6:uint) : void
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param4,20,Skin.of(param6),3);
         s.addChild(g);
         var l:PixLabel = new PixLabel(PixelText.fit(param5,param4 - 10,1),1,Skin.INK,PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.centreIn(20);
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
         if(id == "newLevel")
         {
            this.startNew();
            return;
         }
         if(id == "sort")
         {
            this.byName = !this.byName;
            this.fill();
            return;
         }
         var at:int = id.indexOf(":");
         if(at < 0)
         {
            return;
         }
         var what:String = id.substr(0,at);
         var key:String = id.substr(at + 1);
         if(what == "edit")
         {
            this.open(key);
            return;
         }
         if(what == "code")
         {
            var rec:Object = Levels.get(key);
            if(rec != null)
            {
               this.close();
               if(this.editor != null)
               {
                  this.editor.reloadFromLibrary(key);
                  this.editor.showCodeBox();
               }
               else
               {
                  this.preloader.openEditorLevel(key);
               }
            }
            return;
         }
         if(what == "del")
         {
            if(this.armed != key)
            {
               this.armed = key;
               this.confirms = 1;
               this.fill();
               this.setStatus("DELETE THIS LEVEL? CLICK DELETE AGAIN");
               return;
            }
            this.confirms++;
            if(this.confirms < 3)
            {
               this.fill();
               this.setStatus(this.confirms == 2 ? "SURE? THE LEVEL GOES FOR GOOD -- CLICK ONCE MORE" : "DELETE THIS LEVEL? CLICK DELETE AGAIN");
               return;
            }
            Levels.remove(key);
            this.armed = "";
            this.confirms = 0;
            this.fill();
            this.setStatus("LEVEL DELETED -- THE CODE IS GONE TOO");
         }
      }

      /** Open a level: in the editor behind this screen, or in a new one. */
      private function open(param1:String) : void
      {
         var rec:Object = Levels.get(param1);
         if(rec == null)
         {
            return;
         }
         if(this.editor != null)
         {
            this.editor.reloadFromLibrary(param1);
            this.close();
            return;
         }
         this.close();
         this.preloader.openEditorLevel(param1);
      }

      /** A level that is not on the list until it is saved: blank, in the editor. */
      private function startNew() : void
      {
         EditorState.clear();
         EditorState.save();
         this.close();
         if(this.editor != null)
         {
            this.editor.reloadFromLibrary(null);
            return;
         }
         this.preloader.openEditorLevel(null);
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
