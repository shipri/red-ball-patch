package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.text.TextFormat;

   /**
    * Every level anybody published, as a list you can search.
    *
    * A row is a number, a name and a maker: the number is what a level is
    * called when people share it, and typing it into the box at the top finds
    * that one level.  Typing any other word finds the names and makers that
    * have it in them, so a level can be found by who made it as well as by its
    * number.  A row opens the level's card, which is where PLAY lives.
    */
   public class ExploreScreen extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;
      private static const TITLE_H:int = 42;
      private static const ROWS:int = 8;
      private static const ROW_H:int = 26;
      private static const ROW_Y:int = 104;

      private var preloader:Preloader;
      private var rows:Sprite;
      private var status:PixLabel;
      private var field:TextField;
      private var query:String = "";
      private var offset:int = 0;
      private var limit:int = ROWS;
      private var total:int = 0;
      private var busy:Boolean = false;
      private var entries:Array = [];
      private var leaving:Boolean = false;

      public function ExploreScreen(param1:Preloader)
      {
         super();
         this.preloader = param1;
         this.draw();
         this.load("",0);
      }

      private function draw() : void
      {
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,0,0,W,H,Skin.SKY);
         Skin.rect(bg.graphics,0,0,W,TITLE_H - 2,Skin.PAPER);
         Skin.rule(bg.graphics,0,TITLE_H - 2,W,Skin.INK,2);
         addChild(bg);

         var paper:Shape = new Shape();
         Skin.plate(paper.graphics,4,44,W - 8,H - 52,14);
         addChild(paper);

         var title:PixLabel = new PixLabel("EXPLORE",2,Skin.INK);
         title.x = 14;
         title.y = 0;
         title.centreIn(TITLE_H - 2);
         addChild(title);

         var hint:PixLabel = new PixLabel(PixelText.fit("EVERY PUBLISHED LEVEL, NEWEST FIRST",300,1),1,Skin.MUTED,PixLabel.RIGHT);
         hint.x = W - 14;
         hint.y = 0;
         hint.centreIn(TITLE_H - 2);
         addChild(hint);

         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 14;
         fmt.color = Skin.INK;
         this.field = new TextField();
         this.field.defaultTextFormat = fmt;
         this.field.background = true;
         this.field.backgroundColor = Skin.BONE;
         this.field.border = true;
         this.field.borderColor = Skin.EDGE;
         this.field.type = TextFieldType.INPUT;
         this.field.maxChars = 24;
         this.field.x = 14;
         this.field.y = 54;
         this.field.width = 380;
         this.field.height = 24;
         this.field.name = "exploreField";
         this.field.addEventListener("keyDown",this.onKey);
         addChild(this.field);

         this.button("go",402,53,80,26,"FIND",0x1B6B36);
         this.button("all",488,53,48,26,"ALL",0x1E2A33);

         var rule:Shape = new Shape();
         Skin.rule(rule.graphics,10,86,W - 20,Skin.INK,1);
         addChild(rule);

         this.rows = new Sprite();
         this.rows.name = "exploreRows";
         addChild(this.rows);

         this.status = this.makeStatus("");
         this.button("prev",14,352,86,26,"PREV",0x1E2A33);
         this.button("next",106,352,86,26,"NEXT",0x1E2A33);
         this.button("close",442,352,94,26,"BACK",0x3A1E1E);
      }

      private function makeStatus(param1:String) : PixLabel
      {
         var label:PixLabel = new PixLabel(PixelText.fit(param1,W - 32,1),1,Skin.MUTED);
         label.name = "exploreStatus";
         label.x = 18;
         label.y = 328;
         addChild(label);
         return label;
      }

      private function setStatus(param1:String, param2:uint = 0) : void
      {
         if(this.status != null && this.status.parent != null)
         {
            this.status.parent.removeChild(this.status);
         }
         this.status = this.makeStatus(param1);
         if(param2 != 0)
         {
            this.status.colourOf = Skin.ink(param2);
         }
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

      /**
       * Close, but not from inside the click.
       *
       * A clip that takes itself off the stage while its own click is still
       * being dispatched is a half-removed clip: the next click has nothing to
       * land on, which is a button that answers once and never again.  So the
       * screen is marked gone here and taken off on the next frame.
       */
      private function leave() : void
      {
         if(this.leaving)
         {
            return;
         }
         this.leaving = true;
         if(this.field != null)
         {
            this.field.text = "";
         }
         var self:ExploreScreen = this;
         this.addEventListener(Event.ENTER_FRAME,function(param1:Event):void
         {
            if(self.parent != null)
            {
               self.parent.removeChild(self);
            }
         });
      }

      private function onKey(param1:* = null) : void
      {
         try
         {
            if(param1 != null && param1.keyCode == 13)
            {
               this.search();
            }
         }
         catch(e:Error)
         {
         }
      }

      private function search() : void
      {
         var text:String = this.field == null ? "" : this.field.text;
         text = text.split("\r").join("").split("\n").join("").split(" ").join("").toLowerCase();
         this.query = text;
         this.load(text,0);
      }

      private function load(param1:String, param2:int) : void
      {
         if(this.busy)
         {
            return;
         }
         this.busy = true;
         this.offset = param2;
         this.setStatus(param1.length > 0 ? "LOOKING FOR " + param1.toUpperCase() + "..." : "READING THE LIST...",0x7FD4FF);
         var self:ExploreScreen = this;
         Published.explore(param1,this.limit,param2,function(param1b:Boolean, param2b:Object):void
         {
            self.busy = false;
            if(!param1b || param2b == null)
            {
               var why:String = param2b == null || param2b.error == null ? "NO ANSWER" : String(param2b.error).toUpperCase();
               self.setStatus(PixelText.fit("THE BOARD DID NOT ANSWER: " + why,W - 32,1),0xFF7B72);
               return;
            }
            self.entries = param2b.levels is Array ? param2b.levels as Array : [];
            self.total = param2b.total == null ? self.entries.length : int(param2b.total);
            self.fill();
         });
      }

      private function fill() : void
      {
         if(this.leaving)
         {
            return;
         }
         while(this.rows.numChildren > 0)
         {
            this.rows.removeChildAt(0);
         }
         if(this.entries.length == 0)
         {
            this.setStatus(this.query.length > 0 ? "NOTHING MATCHES " + this.query.toUpperCase() : "NOBODY HAS PUBLISHED A LEVEL YET",0);
            return;
         }
         var i:int = 0;
         while(i < this.entries.length && i < ROWS)
         {
            this.row(i,this.entries[i]);
            i++;
         }
         var shown:int = Math.min(this.entries.length,ROWS);
         var from:int = this.offset + 1;
         var line:String = "SHOWING " + from + "-" + (this.offset + shown) + " OF " + this.total;
         if(this.offset + shown < this.total)
         {
            line += " -- NEXT FOR MORE";
         }
         this.setStatus(line,0);
      }

      private function row(param1:int, param2:Object) : void
      {
         var y:Number = ROW_Y + param1 * ROW_H;
         var id:String = String(param2.id);
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,14,y,W - 28,ROW_H - 4,param1 % 2 == 0 ? Skin.PAPER : Skin.ROW_ALT);
         this.rows.addChild(bg);

         var name:PixLabel = new PixLabel(PixelText.fit("ID " + id + "   " + String(param2.name).toUpperCase(),250,1),1,Skin.INK);
         name.x = 22;
         name.y = y + 6;
         this.rows.addChild(name);

         var who:PixLabel = new PixLabel(PixelText.fit("BY " + String(param2.creator).toUpperCase(),168,1),1,Skin.MUTED);
         who.x = 280;
         who.y = y + 6;
         this.rows.addChild(who);

         var runs:int = param2.runs == null ? 0 : int(param2.runs);
         var count:PixLabel = new PixLabel(runs + (runs == 1 ? " RUN" : " RUNS"),1,Skin.MUTED);
         count.x = 452;
         count.y = y + 6;
         this.rows.addChild(count);

         var hit:Sprite = new Sprite();
         var g:Shape = new Shape();
         g.graphics.beginFill(0xFFFFFF,0);
         g.graphics.drawRect(0,0,W - 28,ROW_H - 4);
         g.graphics.endFill();
         hit.addChild(g);
         hit.x = 14;
         hit.y = y;
         hit.name = "open:" + id;
         hit.buttonMode = true;
         hit.mouseChildren = false;
         hit.addEventListener(MouseEvent.CLICK,this.onButton);
         this.rows.addChild(hit);
      }

      private function onButton(param1:MouseEvent) : void
      {
         var s:Sprite = param1.currentTarget as Sprite;
         if(s == null)
         {
            return;
         }
         try
         {
            stage.focus = null;
         }
         catch(eFocus:Error)
         {
         }
         var id:String = s.name;
         if(id == "close")
         {
            this.leave();
            return;
         }
         if(id == "go")
         {
            this.search();
            return;
         }
         if(id == "all")
         {
            if(this.field != null)
            {
               this.field.text = "";
            }
            this.query = "";
            this.load("",0);
            return;
         }
         if(id == "next")
         {
            if(this.offset + this.limit < this.total)
            {
               this.load(this.query,this.offset + this.limit);
            }
            else
            {
               this.setStatus("THAT IS THE END OF THE LIST",0);
            }
            return;
         }
         if(id == "prev")
         {
            if(this.offset > 0)
            {
               this.load(this.query,Math.max(0,this.offset - this.limit));
            }
            else
            {
               this.setStatus("THAT IS THE START OF THE LIST",0);
            }
            return;
         }
         var at:int = id.indexOf(":");
         if(at < 0)
         {
            return;
         }
         this.open(id.substr(at + 1));
      }

      private function open(param1:String) : void
      {
         var self:ExploreScreen = this;
         this.setStatus("OPENING ID " + param1 + "...",0x7FD4FF);
         Published.fetch(param1,function(param1b:Boolean, param2:Object):void
         {
            if(!param1b || param2 == null || param2.code == null)
            {
               var why:String = param2 == null || param2.error == null ? "NO ANSWER" : String(param2.error).toUpperCase();
               self.setStatus(PixelText.fit("COULD NOT OPEN THAT LEVEL: " + why,W - 32,1),0xFF7B72);
               return;
            }
            self.preloader.openLevel(param2);
         });
      }
   }
}
