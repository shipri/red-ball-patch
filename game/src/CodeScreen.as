package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.text.TextFormat;

   /**
    * The level screen the game has instead of an editor.
    *
    * Levels are drawn on a page beside the game, where a level is a whole
    * window; on a 550x400 stage there is room for a code and a name, so that
    * is what this screen is.  Paste a map, name it, and it can be played, kept
    * on this machine, or published under a number anybody can type.
    *
    * A published level belongs to the copy of the game that published it: the
    * token in the settings is what makes it yours, and UPDATE -- which lists
    * the levels this copy published -- puts a new map in place of the old one
    * and empties its board, because every run on it was made on a map that no
    * longer exists.
    */
   public class CodeScreen extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;
      private static const TITLE_H:int = 42;

      private var preloader:Preloader;
      private var codeField:TextField;
      private var nameField:TextField;
      private var status:PixLabel;
      private var sheet:Sprite = null;
      private var busy:Boolean = false;
      private var armed:String = "";

      public function CodeScreen(param1:Preloader, param2:String = null)
      {
         super();
         this.preloader = param1;
         this.draw();
         if(param2 != null && param2.length > 0)
         {
            this.codeField.text = param2;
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
         Skin.plate(paper.graphics,4,44,W - 8,H - 52,14);
         addChild(paper);

         var title:PixLabel = new PixLabel("LEVEL CODE",2,Skin.INK);
         title.x = 14;
         title.y = 0;
         title.centreIn(TITLE_H - 2);
         addChild(title);

         var hint:PixLabel = new PixLabel(PixelText.fit("PASTE A MAP, NAME IT, PLAY IT OR PUBLISH IT",320,1),1,Skin.MUTED,PixLabel.RIGHT);
         hint.x = W - 14;
         hint.y = 0;
         hint.centreIn(TITLE_H - 2);
         addChild(hint);

         var cap:PixLabel = new PixLabel("THE CODE -- CLICK THE BOX, THEN CTRL+V",1,Skin.MUTED);
         cap.x = 14;
         cap.y = 52;
         addChild(cap);

         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 11;
         fmt.color = Skin.INK;
         fmt.leftMargin = 2;
         this.codeField = new TextField();
         this.codeField.defaultTextFormat = fmt;
         this.codeField.background = true;
         this.codeField.backgroundColor = Skin.BONE;
         this.codeField.border = true;
         this.codeField.borderColor = Skin.EDGE;
         this.codeField.type = TextFieldType.INPUT;
         this.codeField.multiline = true;
         this.codeField.wordWrap = true;
         this.codeField.maxChars = 60000;
         this.codeField.x = 14;
         this.codeField.y = 66;
         this.codeField.width = W - 32;
         this.codeField.height = 104;
         this.codeField.name = "codeField";
         addChild(this.codeField);

         var nameCap:PixLabel = new PixLabel("NAME FOR PUBLISHING",1,Skin.MUTED);
         nameCap.x = 14;
         nameCap.y = 174;
         addChild(nameCap);

         this.nameField = new TextField();
         this.nameField.defaultTextFormat = fmt;
         this.nameField.background = true;
         this.nameField.backgroundColor = Skin.BONE;
         this.nameField.border = true;
         this.nameField.borderColor = Skin.EDGE;
         this.nameField.type = TextFieldType.INPUT;
         this.nameField.maxChars = 16;
         this.nameField.x = 14;
         this.nameField.y = 188;
         this.nameField.width = 250;
         this.nameField.height = 22;
         this.nameField.name = "nameField";
         this.nameField.text = Profile.hasName() ? "" : "";
         addChild(this.nameField);

         var maker:PixLabel = new PixLabel(PixelText.fit("MADE BY " + (Profile.hasName() ? Profile.getName().toUpperCase() : "NOBODY YET -- SET A NAME IN SETTINGS"),272,1),1,Skin.MUTED);
         maker.x = 272;
         maker.y = 192;
         addChild(maker);

         this.status = this.makeStatus("NOTHING PASTED YET");
         this.button("play",14,220,96,26,"PLAY",0x1B6B36);
         this.button("save",116,220,86,26,"SAVE",0x24313C);
         this.button("publish",208,220,112,26,"PUBLISH",0x2E5B75);
         this.button("update",326,220,120,26,"PUBLISH UPDATE",0x4A3A75);

         this.button("mine",14,256,104,26,"MY LEVELS",0x1E2A33);
         this.button("explore",124,256,104,26,"EXPLORE",0x1B5B7A);
         this.button("find",234,256,96,26,"FIND BY ID",0x1E2A33);
         this.button("close",446,256,90,26,"BACK",0x3A1E1E);

         var foot:PixLabel = new PixLabel(PixelText.fit("SAVE KEEPS THE MAP HERE; PUBLISH GIVES IT A NUMBER ANYBODY CAN TYPE",W - 32,1),1,Skin.MUTED);
         foot.x = 14;
         foot.y = 292;
         addChild(foot);

         var foot2:PixLabel = new PixLabel(PixelText.fit("PUBLISH UPDATE REPLACES ONE OF YOUR PUBLISHED MAPS AND WIPES ITS BOARD",W - 32,1),1,Skin.MUTED);
         foot2.x = 14;
         foot2.y = 310;
         addChild(foot2);
      }

      private function makeStatus(param1:String) : PixLabel
      {
         var label:PixLabel = new PixLabel(PixelText.fit(param1,W - 32,1),1,Skin.MUTED);
         label.name = "codeStatus";
         label.x = 14;
         label.y = 332;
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

      // ---- what the buttons do ----------------------------------------------

      private function onButton(param1:MouseEvent) : void
      {
         var s:Sprite = param1.currentTarget as Sprite;
         if(s == null)
         {
            return;
         }
         this.letGo();
         var id:String = s.name;
         if(id == "close")
         {
            this.close();
            return;
         }
         if(id == "mine")
         {
            this.preloader.openLevelsScreen();
            return;
         }
         if(id == "explore")
         {
            this.preloader.openExploreScreen();
            return;
         }
         if(id == "find")
         {
            this.preloader.openSearchBox();
            return;
         }
         if(id == "play")
         {
            this.play();
            return;
         }
         if(id == "save")
         {
            this.save();
            return;
         }
         if(id == "publish")
         {
            this.publish();
            return;
         }
         if(id == "update")
         {
            this.showMine();
         }
      }

      /** Take the focus off the boxes: a field left focused eats the mouse. */
      private function letGo() : void
      {
         try
         {
            stage.focus = null;
         }
         catch(e:Error)
         {
         }
      }

      private function code() : String
      {
         var text:String = this.codeField == null ? "" : this.codeField.text;
         return text.split("\r").join("").split("\n").join("").split(" ").join("").toLowerCase();
      }

      private function mapName() : String
      {
         var typed:String = Profile.clean(this.nameField == null ? "" : this.nameField.text);
         if(typed.length > 0)
         {
            return typed;
         }
         if(Profile.hasName())
         {
            return Profile.getName();
         }
         return "UNTITLED";
      }

      /** The kept level whose code is this one, or null. */
      private function keptFor(param1:String) : Object
      {
         var list:Array = Levels.all();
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

      private function play() : void
      {
         var text:String = this.code();
         if(text.length < 10)
         {
            this.setStatus("PASTE A CODE FIRST -- IT STARTS WITH RB1L",0xFF7B72);
            return;
         }
         var why:String = EditorState.fromCode(text);
         if(why != null)
         {
            this.setStatus(PixelText.fit("THAT CODE WILL NOT LOAD: " + why.toUpperCase(),W - 32,1),0xFF7B72);
            return;
         }
         var kept:Object = this.keptFor(text);
         Published.none();
         Published.playingName = this.mapName();
         Published.playingMaker = Profile.getName();
         Published.playingLocalId = kept == null ? "" : String(kept.id);
         if(kept != null && String(kept.pub).length > 0)
         {
            Published.playingId = String(kept.pub);
         }
         EditorState.save();
         Replay.stopWatching();
         Replay.stopGhosts();
         Preloader.startLevelNum = EditorState.LEVEL_ID;
         PlayedLevels.note(text,Published.playingName,Published.playingId);
         this.close();
         try
         {
            this.preloader.gotoAndStop("game");
         }
         catch(e:Error)
         {
         }
      }

      private function save() : void
      {
         var text:String = this.code();
         if(text.length < 10)
         {
            this.setStatus("NOTHING TO SAVE -- THE CODE BOX IS EMPTY",0xFF7B72);
            return;
         }
         var kept:Object = this.keptFor(text);
         var id:String = Levels.put(this.mapName(),text,kept == null ? null : String(kept.id));
         this.setStatus("SAVED AS " + this.mapName().toUpperCase() + " -- IT IS IN MY LEVELS",0x9BE86A);
      }

      private function publish() : void
      {
         if(this.busy)
         {
            return;
         }
         var text:String = this.code();
         if(text.length < 10)
         {
            this.setStatus("PASTE A CODE FIRST -- PUBLISHING SENDS THAT MAP",0xFF7B72);
            return;
         }
         var self:CodeScreen = this;
         var label:String = this.mapName();
         this.busy = true;
         this.setStatus("PUBLISHING " + label.toUpperCase() + "...",0x7FD4FF);
         Published.publish(text,label,function(param1:Boolean, param2:Object):void
         {
            self.busy = false;
            if(!param1 || param2 == null || param2.id == null)
            {
               var why:String = param2 == null || param2.error == null ? "NO ANSWER FROM THE BOARD" : String(param2.error).toUpperCase();
               self.setStatus(PixelText.fit("COULD NOT PUBLISH: " + why,W - 32,1),0xFF7B72);
               return;
            }
            var made:String = String(param2.id);
            // a map that is published is a map worth keeping: it joins MY
            // LEVELS with its number, so it can be played and updated from
            // here without the code being pasted again
            var kept:Object = self.keptFor(text);
            if(kept == null)
            {
               Levels.markPublished(Levels.put(label,text,null),made);
            }
            else
            {
               // the name typed here wins: the level is renamed in MY LEVELS
               // and the number it answers to is kept beside it
               Levels.put(label,text,String(kept.id));
               Levels.markPublished(String(kept.id),made);
            }
            Published.playingId = made;
            Published.playingName = label;
            Published.playingMaker = Profile.getName();
            self.setStatus("PUBLISHED AS ID " + made + " -- TYPE " + made + " TO PLAY IT ANYWHERE",0x9BE86A);
         });
      }

      // ---- the levels this copy published -----------------------------------

      private function showMine() : void
      {
         if(this.sheet != null || this.busy)
         {
            return;
         }
         if(this.code().length < 10)
         {
            this.setStatus("PASTE THE NEW VERSION OF THE MAP FIRST, THEN PUBLISH UPDATE",0xFF7B72);
            return;
         }
         var self:CodeScreen = this;
         var sheet:Sprite = new Sprite();
         sheet.name = "mineSheet";
         var shade:Shape = new Shape();
         shade.graphics.beginFill(0x000000,0.62);
         shade.graphics.drawRect(0,0,W,H);
         shade.graphics.endFill();
         sheet.addChild(shade);
         var panel:Shape = new Shape();
         Skin.plate(panel.graphics,30,60,W - 60,290,16);
         sheet.addChild(panel);
         var title:PixLabel = new PixLabel("PUBLISH UPDATE",2,Skin.INK);
         title.x = 48;
         title.y = 66;
         sheet.addChild(title);
         var note:PixLabel = new PixLabel("",1,Skin.MUTED);
         note.name = "mineNote";
         note.x = 48;
         note.y = 96;
         note.text = "READING YOUR PUBLISHED LEVELS...";
         sheet.addChild(note);
         var rows:Sprite = new Sprite();
         rows.name = "mineRows";
         sheet.addChild(rows);
         sheet.addChild(this.makeSheetButton("mineCancel",386,318,110,26,"CANCEL",0x1E2A33));
         this.addChild(sheet);
         this.sheet = sheet;
         this.setStatus("PICK THE LEVEL THE PASTED MAP REPLACES",0x7FD4FF);

         Published.mine(function(param1:Boolean, param2:Object):void
         {
            if(sheet.parent == null)
            {
               return;
            }
            var list:Array = param1 && param2 != null && param2.levels is Array ? param2.levels as Array : [];
            note.text = param1 ? "" : "THE BOARD DID NOT ANSWER -- TRY AGAIN IN A MOMENT";
            if(!param1)
            {
               note.colourOf = Skin.ink(0xFF7B72);
               return;
            }
            if(list.length == 0)
            {
               note.text = "THIS COPY HAS NOT PUBLISHED ANY LEVELS YET";
               return;
            }
            var i:int = 0;
            while(i < list.length && i < 8)
            {
               self.mineRow(rows,i,list[i]);
               i++;
            }
            note.text = "UPDATING WIPES THAT LEVEL'S BOARD -- ITS RUNS WERE ON THE OLD MAP";
         });
      }

      private function mineRow(param1:Sprite, param2:int, param3:Object) : void
      {
         var y:Number = 120 + param2 * 24;
         var id:String = String(param3.id);
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,44,y,W - 88,22,param2 % 2 == 0 ? Skin.PAPER : Skin.ROW_ALT);
         param1.addChild(bg);
         var line:String = "ID " + id + "   " + String(param3.name).toUpperCase() +
            "   " + String(param3.runs == null ? 0 : int(param3.runs)) + " RUNS";
         var label:PixLabel = new PixLabel(PixelText.fit(line,420,1),1,Skin.INK);
         label.x = 52;
         label.y = y + 7;
         param1.addChild(label);
         var chip:Sprite = new Sprite();
         var g:Shape = new Shape();
         var hot:Boolean = this.armed == id;
         Skin.chip(g.graphics,86,20,hot ? 0x7A2B25 : 0x2E5B75,3);
         chip.addChild(g);
         var cl:PixLabel = new PixLabel(hot ? "SURE?" : "UPDATE",1,Skin.INK,PixLabel.CENTER);
         cl.x = 43;
         cl.centreIn(20);
         chip.addChild(cl);
         chip.x = 462;
         chip.y = y + 1;
         chip.name = "up:" + id;
         chip.buttonMode = true;
         chip.mouseChildren = false;
         chip.addEventListener(MouseEvent.CLICK,this.onSheetClick);
         param1.addChild(chip);
      }

      private function makeSheetButton(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param4,param5,Skin.of(param7),4);
         s.addChild(g);
         var l:PixLabel = new PixLabel(param6,1,Skin.INK,PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.centreIn(param5);
         s.addChild(l);
         s.x = param2;
         s.y = param3;
         s.name = param1;
         s.buttonMode = true;
         s.mouseChildren = false;
         s.addEventListener(MouseEvent.CLICK,this.onSheetClick);
         return s;
      }

      private function onSheetClick(param1:MouseEvent) : void
      {
         var s:Sprite = param1.currentTarget as Sprite;
         if(s == null)
         {
            return;
         }
         this.letGo();
         this.onSheetButton(s.name);
      }

      private function closeSheet() : void
      {
         if(this.sheet != null && this.sheet.parent != null)
         {
            this.sheet.parent.removeChild(this.sheet);
         }
         this.sheet = null;
         this.armed = "";
      }

      /** The second half of the click that replaces a published map. */
      private function onSheetButton(param1:String) : void
      {
         if(param1 == "mineCancel")
         {
            this.closeSheet();
            this.setStatus("NOTHING CHANGED",0);
            return;
         }
         var at:int = param1.indexOf(":");
         if(at < 0)
         {
            return;
         }
         var id:String = param1.substr(at + 1);
         if(this.armed != id)
         {
            this.armed = id;
            var rows:Sprite = this.sheet == null ? null : this.sheet.getChildByName("mineRows") as Sprite;
            var note:PixLabel = this.sheet == null ? null : this.sheet.getChildByName("mineNote") as PixLabel;
            if(rows != null)
            {
               while(rows.numChildren > 0)
               {
                  rows.removeChildAt(0);
               }
            }
            if(note != null)
            {
               note.text = "CLICK UPDATE AGAIN ON ID " + id + " TO REPLACE ITS MAP";
               note.colourOf = Skin.ink(0xFFC24A);
            }
            var self:CodeScreen = this;
            Published.mine(function(param1:Boolean, param2:Object):void
            {
               if(rows == null || rows.parent == null)
               {
                  return;
               }
               var list:Array = param1 && param2 != null && param2.levels is Array ? param2.levels as Array : [];
               var i:int = 0;
               while(i < list.length && i < 8)
               {
                  self.mineRow(rows,i,list[i]);
                  i++;
               }
            });
            return;
         }
         this.update(id);
      }

      private function update(param1:String) : void
      {
         if(this.busy)
         {
            return;
         }
         var self:CodeScreen = this;
         var text:String = this.code();
         this.busy = true;
         this.setStatus("REPLACING THE MAP OF ID " + param1 + "...",0x7FD4FF);
         var level:String = param1;
         var label:String = this.mapName();
         Published.update(level,text,function(param1:Boolean, param2:Object):void
         {
            self.busy = false;
            if(!param1 || param2 == null || param2.ok == false)
            {
               var why:String = param2 == null || param2.error == null ? "NO ANSWER FROM THE BOARD" : String(param2.error).toUpperCase();
               self.setStatus(PixelText.fit("COULD NOT UPDATE: " + why,W - 32,1),0xFF7B72);
               return;
            }
            var wiped:int = param2.wiped == null ? 0 : int(param2.wiped);
            // the name typed in this screen is the level's name from now on:
            // on the board and in MY LEVELS
            var kept:Object = self.keptFor(text);
            if(kept != null)
            {
               Levels.put(label,text,String(kept.id));
               Levels.markPublished(String(kept.id),level);
            }
            Records.clear(level);
            self.closeSheet();
            self.setStatus(PixelText.fit("ID " + level + " IS NOW \"" + label.toUpperCase() + "\", WITH THE PASTED MAP -- ITS BOARD IS EMPTY (" + wiped + " RUNS WIPED)",W - 32,1),0x9BE86A);
         },label);
      }

      // ---- the sheet's own clicks -------------------------------------------

      public function close() : void
      {
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
      }
   }
}
