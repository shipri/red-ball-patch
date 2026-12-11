package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.text.TextFormat;

   /**
    * The maps kept on this computer.
    *
    * A level gets here by being pasted on the level code screen and saved, so
    * the list is the maps this player has, published or not.  A row plays it,
    * shows its code (so it can be copied into a chat), publishes it -- or,
    * when it is already published, replaces the published map with this one --
    * and deletes it.  Deleting asks twice, because there is nothing behind it.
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
      private var rows:Sprite;
      private var status:PixLabel;
      private var list:Array;
      private var armed:String = "";
      private var confirms:int = 0;
      private var byName:Boolean = false;
      private var busy:Boolean = false;

      public function LevelsScreen(param1:Preloader)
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

         var title:PixLabel = new PixLabel("YOUR LEVELS",2,Skin.INK);
         title.x = 14;
         title.y = 0;
         title.centreIn(TITLE_H - 2);
         addChild(title);

         var hint:PixLabel = new PixLabel(PixelText.fit("PASTED MAPS, KEPT HERE",250,1),1,Skin.MUTED,PixLabel.RIGHT);
         hint.x = W - 14;
         hint.y = 0;
         hint.centreIn(TITLE_H - 2);
         addChild(hint);

         this.rows = new Sprite();
         this.rows.name = "levelRows";
         addChild(this.rows);

         this.status = this.makeStatus("");

         this.button("newLevel",14,BUTTON_Y,116,BUTTON_H,"PASTE ONE",0x1B6B36);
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
            this.setStatus("NOTHING KEPT YET -- PASTE ONE PUTS A MAP HERE");
            return;
         }
         var i:int = 0;
         while(i < this.list.length && i < ROWS)
         {
            this.row(i,this.list[i]);
            i++;
         }
         var more:int = this.list.length - ROWS;
         this.setStatus(String(this.list.length) + " MAP" + (this.list.length == 1 ? "" : "S") +
            (more > 0 ? " -- " + more + " MORE, THE " + (this.byName ? "SORT" : "OLDEST") + " ONES ARE NOT SHOWN" : ""));
      }

      private function row(param1:int, param2:Object) : void
      {
         var id:String = String(param2.id);
         var y:Number = PLATE_Y + 10 + param1 * ROW_H;
         var tall:Number = ROW_H - 4;
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,14,y,W - 28,tall,param1 % 2 == 0 ? Skin.PAPER : Skin.ROW_ALT);
         this.rows.addChild(bg);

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
         var pb:int = Records.bestLevel(param2);
         if(pb > 0)
         {
            bestLine = "BEST " + Replay.clock(pb);
            bestColour = Skin.ink(0x9BE86A);
         }
         var pbLabel:PixLabel = new PixLabel(bestLine,1,bestColour);
         pbLabel.x = 22;
         pbLabel.y = y + 16;
         this.rows.addChild(pbLabel);

         var when:PixLabel = new PixLabel("SAVED " + Levels.whenText(Number(param2.mod)),1,Skin.MUTED);
         when.x = 148;
         when.y = y + 16;
         this.rows.addChild(when);

         var isArmed:Boolean = this.armed == id;
         this.chip("play:" + id,292,y + 7,52,"PLAY",0x1B6B36);
         this.chip("code:" + id,348,y + 7,52,"CODE",0x24313C);
         this.chip("put:" + id,404,y + 7,76,isArmed && pub.length > 0 ? "SURE?" : (pub.length > 0 ? "UPDATE" : "PUBLISH"),isArmed ? 0x7A2B25 : 0x2E5B75);
         this.chip("del:" + id,484,y + 7,52,isArmed && pub.length == 0 ? "SURE?" : "DELETE",0x3A1E1E);
      }

      private function chip(param1:String, param2:Number, param3:Number, param4:Number, param5:String, param6:uint) : void
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param4,20,Skin.of(param6),3);
         s.addChild(g);
         var l:PixLabel = new PixLabel(PixelText.fit(param5,param4 - 8,1),1,Skin.INK,PixLabel.CENTER);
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
            if(this.parent != null)
            {
               this.parent.removeChild(this);
            }
            return;
         }
         if(id == "newLevel")
         {
            this.preloader.openEditorScreen();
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
         if(what == "play")
         {
            this.play(key);
            return;
         }
         if(what == "code")
         {
            this.showCode(key);
            return;
         }
         if(what == "put")
         {
            this.put(key);
            return;
         }
         if(what == "del")
         {
            if(this.armed != key)
            {
               this.armed = key;
               this.fill();
               this.setStatus("DELETE THIS MAP? CLICK DELETE AGAIN");
               return;
            }
            Levels.remove(key);
            Records.clear("lv:" + key.toLowerCase());
            this.armed = "";
            this.fill();
            this.setStatus("MAP DELETED -- ITS CODE IS GONE TOO");
         }
      }

      /** Play a kept map: its code becomes the level, and its own best is read. */
      private function play(param1:String) : void
      {
         var rec:Object = Levels.get(param1);
         if(rec == null)
         {
            return;
         }
         Published.useLevel(rec);
         var why:String = EditorState.fromCode(String(rec.code));
         if(why != null)
         {
            this.setStatus(PixelText.fit("THAT MAP WILL NOT LOAD: " + why.toUpperCase(),506,1),0xFF7B72);
            return;
         }
         EditorState.save();
         Replay.stopWatching();
         Replay.stopGhosts();
         Preloader.startLevelNum = EditorState.LEVEL_ID;
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
         try
         {
            this.preloader.gotoAndStop("game");
         }
         catch(e:Error)
         {
         }
      }

      /** The code, in a box that can be selected and copied with Ctrl+C. */
      private function showCode(param1:String) : void
      {
         var rec:Object = Levels.get(param1);
         if(rec == null)
         {
            return;
         }
         var old:Sprite = this.getChildByName("codeSheet") as Sprite;
         if(old != null)
         {
            removeChild(old);
         }
         var sheet:Sprite = new Sprite();
         sheet.name = "codeSheet";
         var shade:Shape = new Shape();
         shade.graphics.beginFill(0x000000,0.6);
         shade.graphics.drawRect(0,0,W,H);
         shade.graphics.endFill();
         sheet.addChild(shade);
         var panel:Shape = new Shape();
         Skin.plate(panel.graphics,20,50,W - 40,300,16);
         sheet.addChild(panel);
         var title:PixLabel = new PixLabel(String(rec.name).toUpperCase(),2,Skin.INK);
         title.x = 38;
         title.y = 58;
         sheet.addChild(title);
         var note:PixLabel = new PixLabel("CLICK THE CODE, THEN CTRL+A AND CTRL+C",1,Skin.MUTED);
         note.x = 38;
         note.y = 88;
         sheet.addChild(note);
         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 10;
         fmt.color = Skin.INK;
         var box:TextField = new TextField();
         box.defaultTextFormat = fmt;
         box.background = true;
         box.backgroundColor = Skin.BONE;
         box.border = true;
         box.borderColor = Skin.EDGE;
         box.type = TextFieldType.INPUT;
         box.multiline = true;
         box.wordWrap = true;
         box.x = 38;
         box.y = 108;
         box.width = W - 76;
         box.height = 190;
         box.text = String(rec.code);
         box.name = "codeBox";
         sheet.addChild(box);
         var close:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,110,26,Skin.of(0x1E2A33),4);
         close.addChild(g);
         var cl:PixLabel = new PixLabel("CLOSE",1,Skin.INK,PixLabel.CENTER);
         cl.x = 55;
         cl.centreIn(26);
         close.addChild(cl);
         close.x = 38;
         close.y = 310;
         close.name = "codeClose";
         close.buttonMode = true;
         close.mouseChildren = false;
         close.addEventListener(MouseEvent.CLICK,this.onSheet);
         sheet.addChild(close);
         addChild(sheet);
         try
         {
            stage.focus = box;
         }
         catch(eFocus:Error)
         {
         }
      }

      private function onSheet(param1:MouseEvent) : void
      {
         var s:Sprite = param1.currentTarget as Sprite;
         if(s == null || s.name != "codeClose")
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
         var sheet:Sprite = this.getChildByName("codeSheet") as Sprite;
         if(sheet != null && sheet.parent != null)
         {
            sheet.parent.removeChild(sheet);
         }
      }

      /**
       * Publish this map, or put it in place of the map it already published.
       * The second one wipes that level's board, so it is asked for twice.
       */
      private function put(param1:String) : void
      {
         if(this.busy)
         {
            return;
         }
         var rec:Object = Levels.get(param1);
         if(rec == null)
         {
            return;
         }
         var pub:String = String(rec.pub);
         if(pub.length > 0 && this.armed != param1)
         {
            this.armed = param1;
            this.fill();
            this.setStatus("ID " + pub + " BECOMES THIS MAP AND LOSES ITS BOARD -- CLICK UPDATE AGAIN");
            return;
         }
         this.armed = "";
         var self:LevelsScreen = this;
         var code:String = String(rec.code);
         var name:String = String(rec.name);
         this.busy = true;
         if(pub.length > 0)
         {
            this.setStatus("REPLACING THE MAP OF ID " + pub + "...",0x7FD4FF);
            Published.update(pub,code,function(param1b:Boolean, param2:Object):void
            {
               self.busy = false;
               if(!param1b || param2 == null || param2.ok == false)
               {
                  var why:String = param2 == null || param2.error == null ? "NO ANSWER" : String(param2.error).toUpperCase();
                  self.setStatus(PixelText.fit("COULD NOT UPDATE: " + why,506,1),0xFF7B72);
                  return;
               }
               Records.clear(pub);
               self.fill();
               self.setStatus("ID " + pub + " NOW RUNS THIS MAP, AND ITS BOARD IS EMPTY",0x9BE86A);
            },name);
            return;
         }
         this.setStatus("PUBLISHING " + name.toUpperCase() + "...",0x7FD4FF);
         Published.publish(code,name,function(param1b:Boolean, param2:Object):void
         {
            self.busy = false;
            if(!param1b || param2 == null || param2.id == null)
            {
               var why:String = param2 == null || param2.error == null ? "NO ANSWER" : String(param2.error).toUpperCase();
               self.setStatus(PixelText.fit("COULD NOT PUBLISH: " + why,506,1),0xFF7B72);
               return;
            }
            Levels.markPublished(param1,String(param2.id));
            self.fill();
            self.setStatus("PUBLISHED AS ID " + String(param2.id) + " -- TYPE IT ANYWHERE TO PLAY IT",0x9BE86A);
         });
      }
   }
}
