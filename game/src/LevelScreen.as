package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.text.TextField;
   import flash.text.TextFormat;

   /**
    * One published level, as the card a player sees after typing its ID.
    *
    * A level is a name, who made it, its ID and its board -- and PLAY, which
    * puts the level's code back into the editor's store and starts a run of
    * it.  Runs made here are filed under the ID (`Published.levelKey`), so
    * every player of a published level shares one board.
    */
   public class LevelScreen extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;

      private var preloader:Preloader;
      private var data:Object;
      private var status:PixLabel;

      public function LevelScreen(param1:Preloader, param2:Object)
      {
         super();
         this.preloader = param1;
         this.data = param2 == null ? {} : param2;
         this.draw();
      }

      private function draw() : void
      {
         var bg:Shape = new Shape();
         Skin.rect(bg.graphics,0,0,W,H,Skin.SKY);
         addChild(bg);

         var paper:Shape = new Shape();
         Skin.plate(paper.graphics,40,60,W - 80,270,18);
         addChild(paper);

         var name:String = String(this.data.name == null ? "UNTITLED" : this.data.name).toUpperCase();
         var title:PixLabel = new PixLabel(PixelText.fit(name,430,2),2,Skin.INK,PixLabel.CENTER);
         title.x = W / 2;
         title.y = 78;
         addChild(title);

         var maker:PixLabel = new PixLabel(PixelText.fit("BY " + String(this.data.creator == null ? "ANON" : this.data.creator).toUpperCase(),430,1),1,Skin.MUTED,PixLabel.CENTER);
         maker.x = W / 2;
         maker.y = 106;
         addChild(maker);

         // the ID, in a box of its own: it is the thing people read out loud
         var idBox:Shape = new Shape();
         Skin.chip(idBox.graphics,150,26,Skin.BONE,6);
         idBox.x = W / 2 - 75;
         idBox.y = 128;
         addChild(idBox);

         var idLabel:PixLabel = new PixLabel("LEVEL ID  " + String(this.data.id == null ? "?" : this.data.id),1,Skin.INK,PixLabel.CENTER);
         idLabel.x = W / 2;
         idLabel.y = 128;
         idLabel.centreIn(26);
         addChild(idLabel);

         // the code -- the whole level, as one long line of text -- in a box
         // of its own that scrolls: it is too long to be a caption, and it is
         // what somebody copies when they want a copy of the level
         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 11;
         fmt.color = Skin.INK;
         var box:TextField = new TextField();
         box.defaultTextFormat = fmt;
         box.background = true;
         box.backgroundColor = Skin.PAPER;
         box.border = true;
         box.borderColor = Skin.INK;
         box.multiline = true;
         box.wordWrap = true;
         box.selectable = true;
         box.x = 74;
         box.y = 158;
         box.width = 402;
         box.height = 40;
         box.text = String(this.data.code == null ? "" : this.data.code);
         box.name = "levelCode";
         addChild(box);

         var up:Sprite = this.scroller("codeUp",480,156,"^");
         var down:Sprite = this.scroller("codeDown",480,176,"v");

         this.status = new PixLabel("",1,Skin.MUTED,PixLabel.CENTER);
         this.status.name = "levelStatus";
         this.status.x = W / 2;
         this.status.y = 190;
         addChild(this.status);

         this.button("levelPlay",96,268,110,30,"PLAY",0x1B6B36);
         this.button("levelBoard",220,268,110,30,"BOARD",0x24313C);
         this.button("levelClose",344,268,110,30,"CLOSE",0x1E2A33);
      }

      /** A small chip that scrolls the code box a line. */
      private function scroller(param1:String, param2:Number, param3:Number, param4:String) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,22,18,Skin.BONE,4);
         s.addChild(g);
         var l:PixLabel = new PixLabel(param4,1,Skin.INK,PixLabel.CENTER);
         l.x = 11;
         l.centreIn(18);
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

      private function button(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param4,param5,Skin.of(param7),5);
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
         s.addEventListener(MouseEvent.CLICK,this.onButton);
         addChild(s);
         return s;
      }

      private function onButton(param1:MouseEvent) : void
      {
         var s:Sprite = param1.currentTarget as Sprite;
         if(s == null)
         {
            return;
         }
         if(s.name == "codeUp" || s.name == "codeDown")
         {
            var box:TextField = this.getChildByName("levelCode") as TextField;
            if(box != null)
            {
               var at:int = box.scrollV + (s.name == "codeUp" ? -1 : 1);
               if(at < 1)
               {
                  at = 1;
               }
               if(at > box.maxScrollV)
               {
                  at = box.maxScrollV;
               }
               box.scrollV = at;
            }
            return;
         }
         if(s.name == "levelClose")
         {
            this.close();
            return;
         }
         if(s.name == "levelBoard")
         {
            this.board();
            return;
         }
         if(s.name == "levelPlay")
         {
            this.play();
            return;
         }
      }

      /** Its board, laid over the card: the runs filed under its ID. */
      private function board() : void
      {
         var pre:Preloader = this.preloader;
         var data:Object = this.data;
         var screen:RanksScreen = new RanksScreen(String(data.id),function(param1:Array):void
         {
            if(param1 == null || param1.length == 0)
            {
               return;
            }
            this.startPlayed();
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
         },String(data.name == null ? "" : String(data.name)).toUpperCase(),function(param1:Object):void
         {
            this.startPlayed();
            Replay.stopWatching();
            Replay.stopGhosts();
            Replay.setLevelCode(String(data.code));
            Replay.startGhosts([param1]);
            Replay.racing = true;
            Preloader.startLevelNum = EditorState.LEVEL_ID;
            pre.gotoAndStop("game");
         });
         addChild(screen);
      }

      /** Put the level's code in place and say which published level it is. */
      private function startPlayed() : void
      {
         EditorState.fromCode(String(this.data.code));
         Published.playingId = String(this.data.id).toLowerCase();
         Published.playingName = String(this.data.name);
         Published.playingLocalId = "";
         Published.playingMaker = String(this.data.creator);
         EditorState.save();
         PlayedLevels.note(String(this.data.code),String(this.data.name),String(this.data.id));
      }

      /** Start a run of it: its code becomes the level being played. */
      private function play() : void
      {
         var why:String = EditorState.fromCode(String(this.data.code));
         if(why != null)
         {
            this.status.text = PixelText.fit("THAT LEVEL WILL NOT LOAD: " + why.toUpperCase(),430,1);
            return;
         }
         Published.playingId = String(this.data.id).toLowerCase();
         Published.playingName = String(this.data.name);
         Published.playingLocalId = "";
         Published.playingMaker = String(this.data.creator);
         EditorState.save();
         Replay.stopWatching();
         PlayedLevels.note(String(this.data.code),String(this.data.name),String(this.data.id));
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

      public function close() : void
      {
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
      }
   }
}
