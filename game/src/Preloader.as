package
{
   import King.com;
   import com.midasplayer.*;
   import com.midasplayer.particle.Main;
   import flash.display.*;
   import flash.events.*;
   import flash.filters.*;
   import flash.media.*;
   import flash.net.*;
   import flash.text.*;
   import flash.utils.*;
   
   public class Preloader extends MovieClip
   {
      
      public static var levelsAvaiable:int;
      
      public static var mySo:SharedObject;
      
      public static var stageLoaderInfo:LoaderInfo;
      
      public static var stageLink:Stage;
      
      public static var startLevelNum:int = 1;
      
      public var highscoreButton:SimpleButton;
      
      public var transformSound:SoundTransform;
      
      public var playButton:SimpleButton;
      
      public var showLevel:MovieClip;
      
      public var mcLoadLogoBg:MovieClip;
      
      public var kingLogo1:com;
      
      public var overButtonSound:OverButtonSound;
      
      public var newLevelButton:LevelButton;
      
      public var bar:Sprite;
      
      public var newLevelNum:int;
      
      public var holder:Sprite;
      
      public var particles:Main;
      
      public var kingLevelsLabel:MovieClip;
      
      public var levelName:Array;
      
      public static var names:Array;
      
      public var walkthroughButton:SimpleButton;
      
      public var game_name:String;
      
      public var moreGamesButton:SimpleButton;
      
      public var mcKingLoader:DragonLoader;
      
      public var matrix:Array;
      
      public var mochi:String;
      
      public var bg:Sprite;
      
      public var highscoreAvailableText:TextField;
      
      public var levelText:TextField;
      
      public var clickButtonSound:ClickButtonSound;
      
      public var _mochiads_game_id:String;
      
      public var downloadButton:SimpleButton;
      
      public var kingLogo:com;
      
      public var kingLevels:com;
      
      public var selectSprite:Sprite;
      
      public var j:int;
      
      public var EFLogo:MovieClip;
      
      public var EFText:TextField;
      
      public var creditsButton:SimpleButton;
      
      public var i:int;
      
      public var backButton:SimpleButton;
      
      public var l:int;
      
      public var filter:BitmapFilter;
      
      public function Preloader()
      {
         super();
         Diag.init(this);
         ClockDisp.getInstance();
         try
         {
            addFrameScript(0,frame1,1,frame2,2,frame3,3,frame4,4,frame5);
         }
         catch(e1:Error)
         {
            Diag.fail("addFrameScript",e1);
         }
         stage.showDefaultContextMenu = true;
         stageLoaderInfo = loaderInfo;
         stageLink = stage;
         try
         {
            mySo = SharedObject.getLocal("RedBall","/");
            Diag.note("so ok");
         }
         catch(e2:Error)
         {
            Diag.fail("SharedObject",e2);
         }
         if(mySo.data.levelsAvaiable)
         {
            levelsAvaiable = mySo.data.levelsAvaiable;
            if(!KingAPI.isHome && levelsAvaiable > 12)
            {
               levelsAvaiable = 12;
            }
         }
         else
         {
            levelsAvaiable = 1;
         }
      }
      
      public function highscoreClickHandler(param1:MouseEvent) : void
      {
         clickButtonSound.play(0,1);
         KingAPI.openHighscoresLink();
      }
      
      public function preload(param1:Event) : void
      {
         bg = new Sprite();
         bg.buttonMode = true;
         bg.name = "clickBg";
         bg.graphics.beginFill(0,0);
         bg.graphics.lineTo(stage.stageWidth,0);
         bg.graphics.lineTo(stage.stageWidth,stage.stageHeight);
         bg.graphics.lineTo(0,stage.stageHeight);
         bg.graphics.lineTo(0,0);
         bg.graphics.endFill();
         bg.addEventListener(MouseEvent.CLICK,openKingPage);
         this.addChildAt(bg,this.getChildIndex(mcLoadLogoBg));
         mcLoadLogoBg.x = stage.stageWidth / 2 - mcLoadLogoBg.width / 2;
         mcLoadLogoBg.y = stage.stageHeight / 2 - mcLoadLogoBg.height / 2;
         bar = new Sprite();
         bar.graphics.beginFill(16777215,0);
         bar.x = mcLoadLogoBg.x + 5;
         bar.y = mcLoadLogoBg.y + 34;
         bar.graphics.drawRect(0,0,96,5);
         bar.graphics.endFill();
         this.addChild(bar);
         holder = new Sprite();
         this.addChild(holder);
         holder.x = bar.x;
         holder.y = bar.y;
         particles = new Main();
         particles.setEmitterClip(holder);
         this.addChild(particles);
         addEventListener(Event.ENTER_FRAME,onEnterFrame);
      }
      
      public function backButtonHandler(param1:MouseEvent) : void
      {
         gotoAndStop("menu_main");
         clickButtonSound.play(0,1);
      }
      
      public function boxCheckMoveHandler(param1:MouseEvent) : void
      {
         overButtonSound.play(0,1,transformSound);
      }
      
      public function backButtonOverHandler(param1:MouseEvent) : void
      {
         overButtonSound.play(0,1,transformSound);
      }
      
      public function onClickHandler(param1:MouseEvent) : void
      {
         Preloader.startLevelNum = param1.target.num;
         if(param1.target.num == 1 && KingAPI.isHome)
         {
            Game.scoreAvailable = true;
            Game.scoreKills = 0;
         }
         else
         {
            Game.scoreAvailable = false;
         }
         removeChild(selectSprite);
         param1.target.removeEventListener(MouseEvent.MOUSE_OVER,onOverHandler);
         param1.target.removeEventListener(MouseEvent.MOUSE_DOWN,onDownHandler);
         param1.target.removeEventListener(MouseEvent.MOUSE_OUT,onOutHandler);
         gotoAndStop("game");
         clickButtonSound.play(0,1);
      }
      
      public function openKingPage(param1:Event) : void
      {
         KingAPI.openLoaderProgressLink();
      }
      
      public function onEnterFrame(param1:Event) : void
      {
         holder.x = bar.x + bar.width;
         if(framesLoaded == totalFrames)
         {
            particles.kill();
            this.removeChild(particles);
            removeEventListener(Event.ENTER_FRAME,onEnterFrame);
            bg.removeEventListener(MouseEvent.CLICK,openKingPage);
            this.removeChild(bar);
            if(!KingAPI.isHome)
            {
               gotoAndStop(2);
            }
            else
            {
               gotoAndStop(3);
            }
         }
         else
         {
            bar.scaleX = stage.loaderInfo.bytesLoaded / stage.loaderInfo.bytesTotal;
            mcLoadLogoBg.bar.scaleX = 1 - stage.loaderInfo.bytesLoaded / stage.loaderInfo.bytesTotal;
         }
      }
      
      public function moreGamesClickHandler(param1:MouseEvent) : void
      {
         clickButtonSound.play(0,1);
         KingAPI.openOtherGamesLink();
      }
      
      public function playButtonClickHandler(param1:MouseEvent) : void
      {
         gotoAndStop("menu_select_level");
         clickButtonSound.play(0,1);
      }
      
      public function downloadClickHandler(param1:MouseEvent) : void
      {
         clickButtonSound.play(0,1);
         KingAPI.openAddToWebsiteLink();
      }
      
      public function creditsButtonClickHandler(param1:MouseEvent) : void
      {
         gotoAndStop("credits");
         clickButtonSound.play(0,1);
      }
      
      public function launchGame(param1:*) : void
      {
         Diag.note("launchGame");
         try
         {
            mcKingLoader.destroy();
         }
         catch(e5:Error)
         {
            Diag.fail("destroy",e5);
         }
         gotoAndStop(3);
      }
      
      public function kingClickHandler(param1:MouseEvent) : void
      {
         KingAPI.openOtherGamesLink();
      }
      
      internal function frame1() : *
      {
         Diag.note("frame1");
         stop();
         game_name = "red-ball";
         mochi = "193158d9";
         _mochiads_game_id = "8836e503bdb21d70";
         stage.quality = StageQuality.HIGH;
         stage.scaleMode = StageScaleMode.SHOW_ALL;
         gotoAndStop(3);
      }
      
      public function isUrl(param1:Array) : Boolean
      {
         var _loc2_:String = this.stage.loaderInfo.loaderURL;
         var _loc3_:Number = _loc2_.indexOf("://") + 3;
         var _loc4_:Number = Number(_loc2_.indexOf("/",_loc3_));
         var _loc5_:String = _loc2_.substring(_loc3_,_loc4_);
         var _loc6_:Number = _loc5_.lastIndexOf(".") - 1;
         var _loc7_:Number = _loc5_.lastIndexOf(".",_loc6_) + 1;
         _loc5_ = _loc5_.substring(_loc7_,_loc5_.length);
         var _loc8_:int = 0;
         while(_loc8_ < param1.length)
         {
            if(_loc5_ == param1[_loc8_])
            {
               return true;
            }
            _loc8_++;
         }
         return false;
      }
      
      public function walkthroughtClickHandler(param1:MouseEvent) : void
      {
         clickButtonSound.play(0,1);
         KingAPI.openSignLink();
      }
      
      public function onDownHandler(param1:MouseEvent) : void
      {
         param1.target.gotoAndStop(3);
      }
      
      internal function frame5() : *
      {
         stop();
         showLevel.stop();
         selectSprite = new Sprite();
         l = 0;
         levelName = new Array("Select the level you want to play!","Level 1: Move and jump","Level 2: Funny ball","Level 3: Lifts and thorns","Level 4: Axes","Level 5: Jump!","Level 6: Springboards","Level 7: Box bridge","Level 8: Car","Level 9: Ninja on the bridge","Level 10: Red ball on the ball","Level 11: Train","Level 12: Sleep slope","Level 13: Pacman","Level 14: Catapult","Level 15: Shop burglary","Level 16: Short cut","Level 17: The King");
         names = levelName;
         levelText.text = levelName[0];
         showLevel.gotoAndStop(21);
         kingLevels.addEventListener(MouseEvent.CLICK,kingClickHandler);
         if(KingAPI.isHome || Preloader.levelsAvaiable <= 11)
         {
            kingLevelsLabel.visible = false;
            highscoreAvailableText.visible = false;
            kingLevels.visible = false;
         }
         i = 0;
         while(i < 2)
         {
            j = 0;
            while(j < (i == 0 ? 12 : 5))
            {
               ++l;
               newLevelNum = l;
               newLevelButton = new LevelButton(newLevelNum);
               newLevelButton.x = (i == 0 ? 100 : 205) + 30 * j;
               newLevelButton.y = 65 + 50 * i;
               selectSprite.addChild(newLevelButton);
               if(newLevelButton.avaliable)
               {
                  newLevelButton.addEventListener(MouseEvent.CLICK,onClickHandler);
                  newLevelButton.addEventListener(MouseEvent.MOUSE_OVER,onOverHandler);
                  newLevelButton.addEventListener(MouseEvent.MOUSE_DOWN,onDownHandler);
                  newLevelButton.addEventListener(MouseEvent.MOUSE_OUT,onOutHandler);
               }
               else
               {
                  newLevelButton.addEventListener(MouseEvent.MOUSE_OVER,onOverHandler);
                  newLevelButton.addEventListener(MouseEvent.MOUSE_OUT,onOutHandler);
               }
               ++j;
            }
            ++i;
         }
         addChild(selectSprite);
         addEditorButton();
         matrix = new Array();
         matrix = matrix.concat([0.4,0.4,0.4,0,0]);
         matrix = matrix.concat([0.4,0.4,0.4,0,0]);
         matrix = matrix.concat([0.4,0.4,0.4,0,0]);
         matrix = matrix.concat([0,0,0,1,0]);
         filter = new ColorMatrixFilter(matrix);
      }
      
      /** The way into the level editor, from the screen the Play button opens. */
      private function addEditorButton() : void
      {
         var btn:Sprite = new Sprite();
         var shape:Shape = new Shape();
         shape.graphics.beginFill(0x2E7D32);
         shape.graphics.drawRoundRect(0,0,190,34,8,8);
         shape.graphics.endFill();
         shape.graphics.lineStyle(2,0xFFFFFF,0.7);
         shape.graphics.drawRoundRect(1,1,188,32,8,8);
         btn.addChild(shape);
         var fmt:TextFormat = new TextFormat();
         fmt.size = 16;
         fmt.font = "Consolas";
         fmt.bold = true;
         fmt.color = 0xFFFFFF;
         fmt.align = "center";
         var tf:TextField = new TextField();
         tf.defaultTextFormat = fmt;
         tf.text = "LEVEL EDITOR";
         tf.width = 190;
         tf.height = 20;
         tf.y = 7;
         tf.selectable = false;
         tf.mouseEnabled = false;
         btn.addChild(tf);
         btn.x = (550 - 190) / 2;
         btn.y = 330;
         btn.buttonMode = true;
         btn.addEventListener(MouseEvent.CLICK,openEditor);
         addChild(btn);
      }
      
      public function openEditor(param1:MouseEvent) : void
      {
         addChild(new EditorScreen(this));
      }
      
      internal function frame2() : *
      {
         Diag.note("frame2");
         try
         {
            mcKingLoader.addEventListener(DragonLoader.LAUNCH_GAME,launchGame);
            mcKingLoader.init(game_name,mochi);
            Diag.note("frame2 done");
         }
         catch(e4:Error)
         {
            Diag.fail("frame2",e4);
         }
      }
      
      internal function frame3() : *
      {
         Diag.note("frame3");
         stop();
         overButtonSound = new OverButtonSound();
         clickButtonSound = new ClickButtonSound();
         playButton.addEventListener(MouseEvent.CLICK,playButtonClickHandler);
         moreGamesButton.addEventListener(MouseEvent.CLICK,moreGamesClickHandler);
         creditsButton.addEventListener(MouseEvent.CLICK,creditsButtonClickHandler);
         downloadButton.addEventListener(MouseEvent.CLICK,downloadClickHandler);
         walkthroughButton.addEventListener(MouseEvent.CLICK,walkthroughtClickHandler);
         highscoreButton.addEventListener(MouseEvent.CLICK,highscoreClickHandler);
         transformSound = new SoundTransform(0.5,0);
         playButton.addEventListener(MouseEvent.MOUSE_OVER,boxCheckMoveHandler);
         moreGamesButton.addEventListener(MouseEvent.MOUSE_OVER,boxCheckMoveHandler);
         creditsButton.addEventListener(MouseEvent.MOUSE_OVER,boxCheckMoveHandler);
         downloadButton.addEventListener(MouseEvent.MOUSE_OVER,boxCheckMoveHandler);
         walkthroughButton.addEventListener(MouseEvent.MOUSE_OVER,boxCheckMoveHandler);
         highscoreButton.addEventListener(MouseEvent.MOUSE_OVER,boxCheckMoveHandler);
         kingLogo1.addEventListener(MouseEvent.CLICK,kingClickHandler);
      }
      
      internal function frame4() : *
      {
         backButton.addEventListener(MouseEvent.CLICK,backButtonHandler);
         backButton.addEventListener(MouseEvent.MOUSE_OVER,backButtonOverHandler);
         kingLogo.addEventListener(MouseEvent.CLICK,kingClickHandler);
      }
      
      public function onOutHandler(param1:MouseEvent) : void
      {
         if(param1.target.avaliable)
         {
            param1.target.gotoAndStop(1);
         }
         showLevel.gotoAndStop(21);
         levelText.text = levelName[0];
      }
      
      public function onOverHandler(param1:MouseEvent) : void
      {
         if(param1.target.avaliable)
         {
            param1.target.gotoAndStop(2);
            showLevel.filters = [];
         }
         else
         {
            showLevel.filters = [filter];
         }
         showLevel.gotoAndStop(param1.target.num);
         levelText.text = levelName[param1.target.num];
         overButtonSound.play(0,1,transformSound);
      }
   }
}

