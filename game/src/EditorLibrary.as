package
{
   import flash.display.DisplayObject;
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.text.TextFormat;

   /**
    * The levels on this computer, as tabs.
    *
    * One tab per level, with its name and the day it last changed; pick a tab
    * and the panel under it shows what it is, with EDIT, NEW and DELETE.  The
    * delete asks three times, because there is nothing behind it.
    */
   public class EditorLibrary extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;

      private var editor:EditorScreen;
      private var list:Array;
      private var picked:String;
      private var byName:Boolean = false;
      private var confirms:int = 0;

      public function EditorLibrary(param1:EditorScreen)
      {
         super();
         this.editor = param1;
         this.picked = null;
         this.list = Levels.all();
         var cur:Object = Levels.current();
         if(cur != null)
         {
            this.picked = String(cur.id);
         }
         if(this.picked == null && this.list.length > 0)
         {
            this.picked = String(this.list[0].id);
         }
         this.draw();
      }

      private function pickedRecord() : Object
      {
         var i:int = 0;
         while(i < this.list.length)
         {
            if(String(this.list[i].id) == String(this.picked))
            {
               return this.list[i];
            }
            i++;
         }
         return null;
      }

      private function draw() : void
      {
         while(numChildren > 0)
         {
            removeChildAt(0);
         }

         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,0,0,W,H,Skin.SKY);
         addChild(bg);

         var paper:Shape = new Shape();
         Skin.plate(paper.graphics,20,18,W - 40,H - 40,18);
         addChild(paper);

         var title:PixLabel = new PixLabel("YOUR LEVELS",2,Skin.INK);
         title.x = 38;
         title.y = 28;
         addChild(title);

         var count:PixLabel = new PixLabel(Levels.count() + " KEPT ON THIS COMPUTER",1,Skin.MUTED);
         count.x = 38;
         count.y = 52;
         addChild(count);

         // tabs: three to a row, each the name over its date
         var at:int = 0;
         while(at < this.list.length && at < 6)
         {
            this.tab(this.list[at],38 + (at % 3) * 158,78 + Math.floor(at / 3) * 34);
            at++;
         }
         if(this.list.length == 0)
         {
            var none:PixLabel = new PixLabel("NOTHING SAVED YET -- THE LEVEL IN THE EDITOR IS SAVED HERE",1,Skin.MUTED);
            none.x = 38;
            none.y = 92;
            addChild(none);
         }

         var rec:Object = this.pickedRecord();
         this.panel(rec);

         this.button("libNew",36,338,90,28,"NEW",0x1E2A33);
         this.button("libEdit",134,338,90,28,"EDIT",0x1B6B36);
         this.button("libDelete",232,338,90,28,this.deleteText(),0x5A2A2A);
         this.button("libSort",330,338,90,28,this.byName ? "A-Z" : "NEWEST",0x24313C);
         this.button("libClose",428,338,90,28,"CLOSE",0x1E2A33);
      }

      private function deleteText() : String
      {
         if(this.confirms == 1)
         {
            return "SURE?";
         }
         return this.confirms >= 2 ? "REALLY?" : "DELETE";
      }

      private function tab(param1:Object, param2:Number, param3:Number) : void
      {
         var on:Boolean = String(param1.id) == String(this.picked);
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,150,28,on ? Skin.PICK : Skin.BONE,4);
         s.addChild(g);
         var name:PixLabel = new PixLabel(PixelText.fit(String(param1.name).toUpperCase(),138,1),1,Skin.INK);
         name.x = 6;
         name.y = 2;
         s.addChild(name);
         var when:PixLabel = new PixLabel(Levels.whenText(Number(param1.mod)),1,Skin.MUTED);
         when.x = 6;
         when.y = 14;
         s.addChild(when);
         s.x = param2;
         s.y = param3;
         s.name = "tab:" + param1.id;
         s.buttonMode = true;
         s.mouseChildren = false;
         s.addEventListener(MouseEvent.CLICK,this.onPick);
         addChild(s);
      }

      private function panel(param1:Object) : void
      {
         var box:Shape = new Shape();
         Skin.plate(box.graphics,36,150,478,172,12);
         addChild(box);

         if(param1 == null)
         {
            return;
         }

         var label:PixLabel = new PixLabel("NAME",1,Skin.MUTED);
         label.x = 52;
         label.y = 162;
         addChild(label);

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
         field.x = 52;
         field.y = 176;
         field.width = 300;
         field.height = 24;
         field.text = String(param1.name);
         field.name = "libName";
         addChild(field);

         var when:PixLabel = new PixLabel("LAST CHANGED " + Levels.whenText(Number(param1.mod)),1,Skin.MUTED);
         when.x = 366;
         when.y = 180;
         addChild(when);

         var parts:int = 0;
         var code:String = String(param1.code);
         var info:PixLabel = new PixLabel("PARTS " + this.partCount(code) + "   CODE " + code.length + " CHARACTERS",1,Skin.MUTED);
         info.x = 52;
         info.y = 208;
         addChild(info);

         var codeField:TextField = new TextField();
         codeField.defaultTextFormat = fmt;
         codeField.background = true;
         codeField.backgroundColor = Skin.PAPER;
         codeField.border = true;
         codeField.borderColor = Skin.INK;
         codeField.multiline = true;
         codeField.wordWrap = true;
         codeField.selectable = true;
         codeField.x = 52;
         codeField.y = 226;
         codeField.width = 446;
         codeField.height = 84;
         codeField.text = code;
         codeField.name = "libCode";
         addChild(codeField);
      }

      /** How many parts a code says it has, without decoding it. */
      private function partCount(param1:String) : String
      {
         var bits:Array = param1.split(".");
         return bits.length >= 2 ? String(bits[1]) : "?";
      }

      private function button(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : void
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
         s.addEventListener(MouseEvent.CLICK,this.onButton);
         addChild(s);
      }

      private function onPick(param1:MouseEvent) : void
      {
         var s:DisplayObject = param1.currentTarget as DisplayObject;
         if(s == null)
         {
            return;
         }
         this.picked = s.name.substr(4);
         this.confirms = 0;
         this.rename();
         this.draw();
      }

      private function onButton(param1:MouseEvent) : void
      {
         var s:DisplayObject = param1.currentTarget as DisplayObject;
         if(s == null)
         {
            return;
         }
         var id:String = s.name;
         if(id == "libClose")
         {
            this.close();
            return;
         }
         if(id == "libSort")
         {
            this.byName = !this.byName;
            this.list = this.byName ? Levels.byName() : Levels.all();
            this.draw();
            return;
         }
         if(id == "libNew")
         {
            this.rename();
            var fresh:String = Levels.put("NEW LEVEL",EditorState.toCode());
            this.editor.reloadFromLibrary(fresh);
            this.close();
            return;
         }
         if(id == "libEdit")
         {
            var rec:Object = this.pickedRecord();
            if(rec != null)
            {
               this.rename();
               rec = this.pickedRecord();
               this.editor.reloadFromLibrary(String(rec.id));
               this.close();
            }
            return;
         }
         if(id == "libDelete")
         {
            if(this.picked == null)
            {
               return;
            }
            this.confirms++;
            if(this.confirms < 3)
            {
               this.draw();
               return;
            }
            myLevelsRemove();
            this.confirms = 0;
            this.list = this.byName ? Levels.byName() : Levels.all();
            this.picked = this.list.length > 0 ? String(this.list[0].id) : null;
            this.draw();
         }
      }

      private function myLevelsRemove() : void
      {
         var rec:Object = this.pickedRecord();
         if(rec != null)
         {
            Levels.remove(String(rec.id));
         }
      }

      /** Whatever the name field says becomes the level's name. */
      private function rename() : void
      {
         var field:TextField = this.getChildByName("libName") as TextField;
         var rec:Object = this.pickedRecord();
         if(field == null || rec == null)
         {
            return;
         }
         var name:String = field.text;
         if(name.length == 0)
         {
            return;
         }
         Levels.put(name,String(rec.code),String(rec.id));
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
