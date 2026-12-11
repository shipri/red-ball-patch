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

      private var menuKeysWatched:Boolean = false;

      
      public static var startLevelNum:int = 1;

      /** Web only: whether a run has started here, and whether we have left it. */
      private var webInGame:Boolean = false;
      private var webLeaving:Boolean = false;
      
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
         // The diary first, so anything that goes wrong after this line can
         // still be read with CTRL+ALT+D.  A constructor that throws before
         // the diary exists is a game that sits on its first frame with
         // nothing to show for it.
         Diag.init(this);
         Diag.note("preloader: up");
         // nothing after this may be allowed to stop the constructor: a
         // blocked SharedObject or a player without a clock is a screen that
         // is not themed, not a game that never leaves its first frame
         try
         {
            Skin.applyTheme(Settings.theme());
         }
         catch(eTheme:Error)
         {
            Diag.fail("theme",eTheme);
         }
         try
         {
            ClockDisp.getInstance();
         }
         catch(eClock:Error)
         {
            Diag.fail("clock",eClock);
         }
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
         this.watchWebMenu();
         ArtFactory.holder = this;
      }

      /**
       * On the web the menu has one job: hand the window back to the page.
       *
       * The film is a playtest there, not a game: the levels list, the editor,
       * the credits and the store buttons all lead somewhere a browser window
       * cannot go, and the page already has its own version of every one of
       * them.  So the menu is stripped to a single chip.  Only when the bridge
       * is actually running -- a film opened on its own keeps its menu.
       */
      private function watchWebMenu() : void
      {
         if(!WebBridge.on())
         {
            return;
         }
         addEventListener(Event.ENTER_FRAME,this.onWebMenuFrame);
      }

      private function onWebMenuFrame(param1:Event) : void
      {
         var label:String = "";
         try
         {
            label = currentLabel;
         }
         catch(e:Error)
         {
            return;
         }
         if(this.webLeaving)
         {
            return;
         }
         if(label == "game")
         {
            this.webInGame = true;
            // the tree walk is only worth its cost for a page playtest that is
            // on screen: a warm level being read for its pictures is not
            // drawn, and walking a thousand clips every frame to hide a menu
            // nobody can see is a page that stutters while it works
            if(!Preloader.webOnBreak && WebBridge.webRun)
            {
               // the game's own menu button belongs to the game's own menu: in
               // a playtest it only gets in the way, so it is hidden every
               // frame the run is on screen
               this.hideGameMenus();
            }
            return;
         }
         if(this.webInGame && !this.webLeaving)
         {
            // a run was started from the page and the film is on a menu: the
            // visitor has left the level, and the playtest ends with it
            if(label == "menu_main" || label == "menu_select_level" || label == "credits")
            {
               this.webLeaving = true;
               Diag.note("web: left the level (" + label + "), closing the playtest");
               WebBridge.leave();
               return;
            }
         }
         if(label != "menu_main")
         {
            return;
         }
         if(this.getChildByName("webExit") != null)
         {
            return;
         }
         this.tidyWebMenu();
      }

      private static const MENU_NAMES:Array = ["menuButton","backButton","returnButton",
         "homeButton","playButton","editorButton","moreGamesButton","kingGamesButton",
         "kingGameButton","downloadButton","creditsButton","highscoreButton",
         "pauseButton","settingsButton","soundButton"];

      /**
       * The menu furniture of a running level, hidden during a playtest.
       *
       * The button that gets in the way is not always a child of this clip --
       * a level can put its own menu somewhere deeper -- so the whole tree is
       * walked, a few levels down, every frame a run is on screen.
       */
      private function hideGameMenus() : void
      {
         this.hideMenuIn(this,0);
      }

      private function hideMenuIn(param1:DisplayObjectContainer, param2:int) : void
      {
         if(param1 == null || param2 > 4)
         {
            return;
         }
         var i:int = 0;
         while(i < param1.numChildren)
         {
            var kid:DisplayObject = param1.getChildAt(i);
            i++;
            if(kid == null)
            {
               continue;
            }
            var nm:String = kid.name;
            if(nm != null && nm.length > 0 && MENU_NAMES.indexOf(nm) >= 0)
            {
               kid.visible = false;
               kid.mouseEnabled = false;
               kid.mouseChildren = false;
               continue;
            }
            var box:DisplayObjectContainer = kid as DisplayObjectContainer;
            if(box != null)
            {
               this.hideMenuIn(box,param2 + 1);
            }
         }
      }

      private function tidyWebMenu() : void
      {
         var names:Array = ["playButton","creditsButton","highscoreButton","downloadButton",
            "moreGamesButton","kingGamesButton","kingGameButton","menuButton","backButton",
            "returnButton","editorButton","playedButton","nameButton","searchButton"];
         var i:int = 0;
         while(i < names.length)
         {
            var old:DisplayObject = this.getChildByName(String(names[i]));
            if(old != null)
            {
               old.visible = false;
               old.mouseEnabled = false;
               old.mouseChildren = false;
            }
            i++;
         }
         this.addWebExit();
      }

      private function addWebExit() : void
      {
         var btn:Sprite = new Sprite();
         var panel:Shape = new Shape();
         Skin.chip(panel.graphics,190,30,Skin.GREEN,4);
         btn.addChild(panel);
         var label:PixLabel = new PixLabel("BACK TO THE EDITOR",1,Skin.INK,PixLabel.CENTER);
         label.x = 95;
         label.centreIn(30);
         btn.addChild(label);
         btn.x = stage.stageWidth / 2 - 95;
         btn.y = stage.stageHeight - 56;
         btn.name = "webExit";
         btn.buttonMode = true;
         btn.mouseChildren = false;
         btn.addEventListener(MouseEvent.CLICK,this.onWebExit);
         addChild(btn);
      }

      /** Whether the game on this clip is parked between runs, not drawn. */
      public static var webOnBreak:Boolean = false;

      /** A run has been started from the page: from here, a menu means leaving. */
      public function markWebRun() : void
      {
         this.webInGame = true;
         this.webLeaving = false;
         Preloader.webOnBreak = false;
      }

      private function onWebExit(param1:MouseEvent) : void
      {
         WebBridge.leave();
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
         // How the film fills the window it was given.  SHOW_ALL letterboxes --
         // the stage keeps its 550x400 shape and the window's spare width is
         // black -- which is right for a game and wrong for a player who has
         // asked for the window to be filled.  The launcher can ask for exact,
         // by putting ?scale=exact on the film's URL.
         var wantedScale:String = "showall";
         try
         {
            if(this.loaderInfo.parameters.scale != null)
            {
               wantedScale = String(this.loaderInfo.parameters.scale).toLowerCase();
            }
         }
         catch(eScale:Error)
         {
            wantedScale = "showall";
         }
         if(wantedScale == "exact" || wantedScale == "stretch" || wantedScale == "fill")
         {
            stage.scaleMode = StageScaleMode.EXACT_FIT;
            Diag.note("scale: exact fit");
         }
         else if(wantedScale == "none")
         {
            stage.scaleMode = StageScaleMode.NO_SCALE;
            Diag.note("scale: no scale");
         }
         else
         {
            stage.scaleMode = StageScaleMode.SHOW_ALL;
            Diag.note("scale: show all");
         }
         // The bridge goes up here, never in the constructor.  It talks to a
         // page, a page answers, and an answer arriving while the preloader is
         // still being built re-enters a player that is not ready for it.
         try
         {
            WebBridge.params = this.loaderInfo.parameters;
            WebBridge.baseUrl = this.loaderInfo.loaderURL;
         }
         catch(eParams:Error)
         {
            Diag.fail("bridge/params",eParams);
         }
         try
         {
            WebBridge.install();
         }
         catch(eBridge:Error)
         {
            Diag.fail("bridge/install",eBridge);
         }
         // `boot=wait`: a page that only ever hands this copy a level does not
         // need the menu frame, and building it -- buttons, sounds, listeners,
         // the King loader -- is the part of this film's start-up that a
         // software-rendered player struggles with.  The film waits on frame 1
         // instead; `rbPlay` sends it straight to the level.  Everything the
         // level itself needs is set up here first, so a run behaves the same.
         var wantedBoot:String = "";
         try
         {
            if(this.loaderInfo.parameters.boot != null)
            {
               wantedBoot = String(this.loaderInfo.parameters.boot).toLowerCase();
            }
         }
         catch(eBoot:Error)
         {
            wantedBoot = "";
         }
         if(wantedBoot == "wait")
         {
            try
            {
               overButtonSound = new OverButtonSound();
               clickButtonSound = new ClickButtonSound();
               transformSound = new SoundTransform(0.5,0);
            }
            catch(eSound:Error)
            {
               Diag.fail("boot/sounds",eSound);
            }
            Diag.note("boot: waiting for the editor");
            stop();
            return;
         }
         Diag.note("boot: menu");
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
         matrix = new Array();
         matrix = matrix.concat([0.4,0.4,0.4,0,0]);
         matrix = matrix.concat([0.4,0.4,0.4,0,0]);
         matrix = matrix.concat([0.4,0.4,0.4,0,0]);
         matrix = matrix.concat([0,0,0,1,0]);
         filter = new ColorMatrixFilter(matrix);
      }
      
      /** The way into the level editor, from the main menu. */
      private function addEditorButton() : void
      {
         var btn:Sprite = new Sprite();
         var panel:Shape = new Shape();
         Skin.chip(panel.graphics,132,26,Skin.PAPER,4);
         btn.addChild(panel);
         var label:PixLabel = new PixLabel(PixelText.fit("LEVEL CODE",118,1),1,Skin.INK,PixLabel.CENTER);
         label.x = 66;
         label.centreIn(26);
         btn.addChild(label);
         btn.x = 404;
         btn.y = 266;
         btn.name = "editorButton";
         btn.buttonMode = true;
         btn.mouseChildren = false;
         btn.addEventListener(MouseEvent.CLICK,this.openCodeScreen);
         btn.addEventListener(MouseEvent.MOUSE_OVER,boxCheckMoveHandler);
         addChild(btn);
      }
      
      /** Every published level, as a list: the menu's way into the board. */
      private function addExploreButton() : void
      {
         var btn:Sprite = new Sprite();
         var panel:Shape = new Shape();
         Skin.chip(panel.graphics,132,26,Skin.PAPER,4);
         btn.addChild(panel);
         var label:PixLabel = new PixLabel(PixelText.fit("EXPLORE LEVELS",118,1),1,Skin.INK,PixLabel.CENTER);
         label.x = 66;
         label.centreIn(26);
         label.name = "label";
         btn.addChild(label);
         btn.x = 404;
         btn.y = 298;
         btn.name = "exploreButton";
         btn.buttonMode = true;
         btn.mouseChildren = false;
         btn.addEventListener(MouseEvent.CLICK,this.openExploreScreen);
         addChild(btn);
      }

      /** The player's name, on the menu: one name, kept, used by every run. */
      private function addNameButton() : void
      {
         var btn:Sprite = new Sprite();
         var panel:Shape = new Shape();
         Skin.chip(panel.graphics,132,26,Skin.PAPER,4);
         btn.addChild(panel);
         var label:PixLabel = new PixLabel(PixelText.fit(this.nameButtonText(),118,1),1,Skin.INK,PixLabel.CENTER);
         label.x = 66;
         label.centreIn(26);
         label.name = "label";
         btn.addChild(label);
         btn.x = 404;
         btn.y = 8;
         btn.name = "nameButton";
         btn.buttonMode = true;
         btn.mouseChildren = false;
         btn.addEventListener(MouseEvent.CLICK,this.openNameBox);
         addChild(btn);
      }

      /** Find a level by the ID somebody read out to you. */
      private function addSearchButton() : void
      {
         var btn:Sprite = new Sprite();
         var panel:Shape = new Shape();
         Skin.chip(panel.graphics,132,26,Skin.PAPER,4);
         btn.addChild(panel);
         var label:PixLabel = new PixLabel(PixelText.fit("FIND A LEVEL",118,1),1,Skin.INK,PixLabel.CENTER);
         label.x = 66;
         label.centreIn(26);
         label.name = "label";
         btn.addChild(label);
         btn.x = 404;
         btn.y = 330;
         btn.name = "searchButton";
         btn.buttonMode = true;
         btn.mouseChildren = false;
         btn.addEventListener(MouseEvent.CLICK,this.openSearchBox);
         addChild(btn);
      }

      /** Type an ID, get the level: its name, its maker, its board, PLAY. */
      public function openSearchBox(param1:MouseEvent = null) : void
      {
         if(this.getChildByName("searchBox") != null)
         {
            return;
         }
         var box:Sprite = new Sprite();
         box.name = "searchBox";
         var shade:Shape = new Shape();
         shade.graphics.beginFill(0x000000,0.55);
         shade.graphics.drawRect(0,0,550,400);
         shade.graphics.endFill();
         box.addChild(shade);

         var panel:Shape = new Shape();
         Skin.plate(panel.graphics,75,110,400,190,16);
         box.addChild(panel);

         var title:PixLabel = new PixLabel("FIND A LEVEL",2,Skin.INK);
         title.x = 93;
         title.y = 120;
         box.addChild(title);

         var hint:PixLabel = new PixLabel("TYPE THE ID OF A PUBLISHED LEVEL -- A NUMBER, LIKE 3",1,Skin.MUTED);
         hint.x = 93;
         hint.y = 146;
         box.addChild(hint);

         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 16;
         fmt.color = Skin.INK;
         var field:TextField = new TextField();
         field.defaultTextFormat = fmt;
         field.background = true;
         field.backgroundColor = Skin.PAPER;
         field.border = true;
         field.borderColor = Skin.INK;
         field.type = TextFieldType.INPUT;
         field.maxChars = 8;
         field.x = 93;
         field.y = 160;
         field.width = 364;
         field.height = 26;
         field.name = "searchField";
         box.addChild(field);

         var note:PixLabel = new PixLabel("",1,Skin.MUTED);
         note.x = 93;
         note.y = 192;
         note.name = "searchNote";
         box.addChild(note);

         var go:Sprite = new Sprite();
         var goShape:Shape = new Shape();
         Skin.chip(goShape.graphics,120,26,Skin.GREEN,4);
         go.addChild(goShape);
         var goLabel:PixLabel = new PixLabel("SEARCH",1,Skin.INK,PixLabel.CENTER);
         goLabel.x = 60;
         goLabel.centreIn(26);
         go.addChild(goLabel);
         go.x = 93;
         go.y = 218;
         go.name = "searchGo";
         go.buttonMode = true;
         go.mouseChildren = false;
         go.addEventListener(MouseEvent.CLICK,this.onSearchGo);
         box.addChild(go);

         var cancel:Sprite = new Sprite();
         var cancelShape:Shape = new Shape();
         Skin.chip(cancelShape.graphics,110,26,Skin.PAPER,4);
         cancel.addChild(cancelShape);
         var cancelLabel:PixLabel = new PixLabel("CANCEL",1,Skin.INK,PixLabel.CENTER);
         cancelLabel.x = 55;
         cancelLabel.centreIn(26);
         cancel.addChild(cancelLabel);
         cancel.x = 221;
         cancel.y = 218;
         cancel.name = "searchCancel";
         cancel.buttonMode = true;
         cancel.mouseChildren = false;
         cancel.addEventListener(MouseEvent.CLICK,this.onSearchCancel);
         box.addChild(cancel);

         addChild(box);
         try
         {
            stage.focus = field;
         }
         catch(e:Error)
         {
         }
      }

      private function onSearchCancel(param1:MouseEvent) : void
      {
         var box:Sprite = this.getChildByName("searchBox") as Sprite;
         if(box != null)
         {
            removeChild(box);
         }
      }

      private function onSearchGo(param1:MouseEvent) : void
      {
         var box:Sprite = this.getChildByName("searchBox") as Sprite;
         if(box == null)
         {
            return;
         }
         var field:TextField = box.getChildByName("searchField") as TextField;
         var note:PixLabel = box.getChildByName("searchNote") as PixLabel;
         var id:String = field == null ? "" : field.text;
         id = id.split(" ").join("").toLowerCase();
         if(id.length < 1)
         {
            if(note != null)
            {
               note.text = "TYPE THE LEVEL'S ID -- IT IS A NUMBER, LIKE 3";
               note.colourOf = Skin.ink(0xFF7B72);
            }
            return;
         }
         if(note != null)
         {
            note.text = "LOOKING...";
            note.colourOf = Skin.MUTED;
         }
         var self:Preloader = this;
         Published.fetch(id,function(param1:Boolean, param2:Object):void
         {
            if(box == null || box.parent == null)
            {
               return;
            }
            if(param1 && param2 != null && param2.code != null)
            {
               removeChild(box);
               self.openLevel(param2);
               return;
            }
            if(note != null)
            {
               var why:String = param2 != null && param2.error != null ? String(param2.error).toUpperCase() : "NO LEVEL WITH THAT ID";
               if(why.indexOf("REACH") >= 0)
               {
                  why = "THE BOARD DID NOT ANSWER";
               }
               note.text = PixelText.fit(why,364,1);
               note.colourOf = Skin.ink(0xFF7B72);
            }
         });
      }

      /** A fetched level, opened as its card. */
      public function openLevel(param1:Object) : void
      {
         if(this.getChildByName("levelScreen") != null)
         {
            removeChild(this.getChildByName("levelScreen"));
         }
         var screen:LevelScreen = new LevelScreen(this,param1);
         screen.name = "levelScreen";
         addChild(screen);
      }

      /** The levels this player has opened: play one again, or its board. */
      private function addPlayedButton() : void
      {
         var btn:Sprite = new Sprite();
         var panel:Shape = new Shape();
         Skin.chip(panel.graphics,132,26,Skin.PAPER,4);
         btn.addChild(panel);
         var label:PixLabel = new PixLabel(PixelText.fit("PLAYED LEVELS",118,1),1,Skin.INK,PixLabel.CENTER);
         label.x = 66;
         label.centreIn(26);
         label.name = "label";
         btn.addChild(label);
         btn.x = 404;
         btn.y = 234;
         btn.name = "playedButton";
         btn.buttonMode = true;
         btn.mouseChildren = false;
         btn.addEventListener(MouseEvent.CLICK,this.openPlayedScreen);
         addChild(btn);
      }

      public function openPlayedScreen(param1:MouseEvent = null) : void
      {
         if(this.getChildByName("playedScreen") != null)
         {
            return;
         }
         var screen:PlayedScreen = new PlayedScreen(this);
         screen.name = "playedScreen";
         addChild(screen);
      }

      private function nameButtonText() : String
      {
         return "SETTINGS";
      }

      /** Put the three menu buttons back, after the look has changed. */
      private function redrawMenuButtons() : void
      {
         var names:Array = ["editorButton","playedButton","nameButton","searchButton","exploreButton"];
         var i:int = 0;
         while(i < names.length)
         {
            var old:Sprite = this.getChildByName(String(names[i])) as Sprite;
            if(old != null)
            {
               removeChild(old);
            }
            i++;
         }
         this.addPlayedButton();
         this.addNameButton();
         this.addEditorButton();
         this.addSearchButton();
         this.addExploreButton();
      }

      /**
       * Settings: the name every run is filed under, and which look the game
       * is drawn in.  Both are kept, so it is set once.
       */
      public function openNameBox(param1:MouseEvent = null) : void
      {
         if(this.getChildByName("nameBox") != null)
         {
            return;
         }
         var box:Sprite = new Sprite();
         box.name = "nameBox";
         var shade:Shape = new Shape();
         shade.graphics.beginFill(0x000000,0.55);
         shade.graphics.drawRect(0,0,550,400);
         shade.graphics.endFill();
         box.addChild(shade);

         var panel:Shape = new Shape();
         Skin.plate(panel.graphics,60,96,430,268,16);
         box.addChild(panel);

         var title:PixLabel = new PixLabel("SETTINGS",2,Skin.INK);
         title.x = 78;
         title.y = 102;
         box.addChild(title);

         var nameTitle:PixLabel = new PixLabel("YOUR NAME",1,Skin.MUTED);
         nameTitle.x = 78;
         nameTitle.y = 136;
         box.addChild(nameTitle);

         var field:TextField = new TextField();
         try
         {
            var fmt:TextFormat = new TextFormat();
            fmt.font = "Consolas";
            fmt.size = 14;
            fmt.color = Skin.INK;
            field.defaultTextFormat = fmt;
            field.background = true;
            field.backgroundColor = Skin.PAPER;
            field.border = true;
            field.borderColor = Skin.INK;
            field.selectable = true;
            field.type = "input";
            field.maxChars = 16;
            field.restrict = "A-Za-z0-9 _.-";
         }
         catch(e:Error)
         {
         }
         field.x = 78;
         field.y = 150;
         field.width = 394;
         field.height = 24;
         field.text = Profile.getName();
         field.name = "nameField";
         box.addChild(field);

         var themeTitle:PixLabel = new PixLabel("THEME",1,Skin.MUTED);
         themeTitle.x = 78;
         themeTitle.y = 182;
         box.addChild(themeTitle);

         var dark:Boolean = Settings.theme() == Settings.DARK;
         box.addChild(this.nameBoxButton("themeLight",150,180,86,24,"LIGHT",dark ? 0x141B21 : 0x1B6B36));
         box.addChild(this.nameBoxButton("themeDark",240,180,86,24,"DARK",dark ? 0x1B6B36 : 0x141B21));

         // how hard the engine works: a map of many blocks settles its
         // contacts in fewer passes, which is what stops a heavy level from
         // crawling -- see Settings.physics
         var physTitle:PixLabel = new PixLabel("ENGINE",1,Skin.MUTED);
         physTitle.x = 78;
         physTitle.y = 214;
         box.addChild(physTitle);

         var phys:String = Settings.physics();
         box.addChild(this.nameBoxButton("physAccurate",150,210,86,24,"ACCURATE",phys == Settings.ACCURATE ? 0x1B6B36 : 0x141B21));
         box.addChild(this.nameBoxButton("physBalanced",240,210,86,24,"BALANCED",phys == Settings.BALANCED ? 0x1B6B36 : 0x141B21));
         box.addChild(this.nameBoxButton("physFast",330,210,86,24,"FAST",phys == Settings.FAST ? 0x1B6B36 : 0x141B21));

         var physNote:PixLabel = new PixLabel("ACCURATE IS THE GAME AS IT SHIPPED. FAST IS FOR A SLOW MACHINE ON A HEAVY LEVEL.",1,Skin.MUTED);
         physNote.x = 78;
         physNote.y = 238;
         box.addChild(physNote);

         var note:PixLabel = new PixLabel("",1,Skin.MUTED);
         note.x = 78;
         note.y = 250;
         note.name = "nameNote";
         box.addChild(note);

         box.addChild(this.nameBoxButton("nameOk",292,260,90,26,"SAVE",0x1B6B36));
         box.addChild(this.nameBoxButton("nameCancel",390,260,90,26,"CANCEL",0x1E2A33));

         addChild(box);
         try
         {
            stage.focus = field;
         }
         catch(e:Error)
         {
         }
      }

      /** A button inside the settings box, made the way the menu's are. */
      private function nameBoxButton(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param4,param5,Skin.of(param7),4);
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
         s.addEventListener(MouseEvent.CLICK,this.onNameBox);
         return s;
      }

      private function onNameBox(param1:MouseEvent) : void
      {
         var box:Sprite = this.getChildByName("nameBox") as Sprite;
         if(box == null)
         {
            return;
         }
         var s:DisplayObject = param1.currentTarget as DisplayObject;
         var id:String = s == null ? "" : s.name;
         if(id == "nameCancel")
         {
            this.closeNameBox();
            return;
         }
         if(id == "themeLight" || id == "themeDark")
         {
            Settings.setTheme(id == "themeDark" ? Settings.DARK : Settings.LIGHT);
            Skin.applyTheme(Settings.theme());
            this.removeChild(box);
            this.redrawMenuButtons();
            this.openNameBox();
            return;
         }
         if(id == "physAccurate" || id == "physBalanced" || id == "physFast")
         {
            Settings.setPhysics(id == "physFast" ? Settings.FAST : id == "physBalanced" ? Settings.BALANCED : Settings.ACCURATE);
            Level.refreshIterations();
            this.removeChild(box);
            this.openNameBox();
            return;
         }
         if(id != "nameOk")
         {
            return;
         }
         var field:TextField = box.getChildByName("nameField") as TextField;
         var why:String = Profile.setName(field == null ? "" : field.text);
         if(why != null)
         {
            var note:PixLabel = box.getChildByName("nameNote") as PixLabel;
            if(note != null)
            {
               try
               {
                  note.text = PixelText.fit(why.toUpperCase(),394,1);
               }
               catch(e:Error)
               {
               }
            }
            return;
         }
         this.closeNameBox();
      }

      private function closeNameBox() : void
      {
         var box:Sprite = this.getChildByName("nameBox") as Sprite;
         if(box != null)
         {
            removeChild(box);
         }
         try
         {
            stage.focus = null;
         }
         catch(e:Error)
         {
         }
      }

      public function openEditor(param1:MouseEvent) : void
      {
         openEditorScreen();
      }

      /** Open the editor: from the menu button, or back out of a playtest. */
      /** The list first: a level is picked, or a new one is started. */
      public function openLevelsScreen(param1:MouseEvent = null) : void
      {
         Diag.note("levels: click");
         // a screen that is already up is put away and built again: a list
         // that answers the second time it is asked for is the whole point
         var stale:Sprite = this.getChildByName("levelsScreen") as Sprite;
         if(stale != null)
         {
            removeChild(stale);
         }
         try
         {
            var screen:LevelsScreen = new LevelsScreen(this);
            screen.name = "levelsScreen";
            addChild(screen);
            Diag.note("levels: open");
         }
         catch(err:Error)
         {
            // a list that will not build says so on the menu, in words,
            // rather than leaving the player with a chip that does nothing
            Diag.fail("levels",err);
            Diag.stack(err);
            this.showEditorError(err);
         }
      }

      /** The level code screen, on the code of a kept map when one is named. */
      public function openEditorLevel(param1:String) : void
      {
         var old:Sprite = this.getChildByName("levelsScreen") as Sprite;
         if(old != null)
         {
            removeChild(old);
         }
         var code:String = null;
         if(param1 != null)
         {
            var rec:Object = Levels.get(param1);
            if(rec != null)
            {
               code = String(rec.code);
            }
         }
         try
         {
            addChild(new CodeScreen(this,code));
         }
         catch(err:Error)
         {
            Diag.fail("code",err);
            this.showEditorError(err);
         }
      }

      /**
       * The level screen: a box for a code, a name, and the buttons that hand
       * a map to the board or to the game.  The game has no editor of its own
       * any more -- a map is drawn on the page beside it and arrives here as a
       * code -- so this is what the editor button opens.
       */
      public function openEditorScreen() : void
      {
         try
         {
            SoundMixer.stopAll();
         }
         catch(e:Error)
         {
         }
         Diag.note("code screen: open");
         var open:Sprite = this.getChildByName("codeScreen") as Sprite;
         if(open != null)
         {
            return;
         }
         try
         {
            var screen:CodeScreen = new CodeScreen(this);
            screen.name = "codeScreen";
            addChild(screen);
         }
         catch(err:Error)
         {
            // the screen could not be built: say so on the menu, in words,
            // instead of leaving a player with a button that does nothing
            Diag.fail("code",err);
            this.showEditorError(err);
         }
      }

      /** Everything anybody published, newest first, and a box to search it. */
      public function openCodeScreen(param1:MouseEvent = null) : void
      {
         this.openEditorScreen();
      }

      public function openExploreScreen(param1:MouseEvent = null) : void
      {
         Diag.note("explore: open");
         var stale:Sprite = this.getChildByName("exploreScreen") as Sprite;
         if(stale != null)
         {
            removeChild(stale);
         }
         try
         {
            var screen:ExploreScreen = new ExploreScreen(this);
            screen.name = "exploreScreen";
            addChild(screen);
         }
         catch(err:Error)
         {
            Diag.fail("explore",err);
            this.showEditorError(err);
         }
      }

      /**
       * Put the film between runs, with nothing left running.
       *
       * A page playtest keeps its player: throwing the film away and mounting
       * a new one costs a download, a parse and a whole new player, and doing
       * that for every run is what made a session get slower the longer it
       * went on.  So the page asks for this instead, and the game it already
       * has lets go of its level and waits -- it does not go back to the menu,
       * because a menu is a different frame of this film, and a different
       * frame is a different game: a new one built for every run, with the old
       * one's clips, sounds and listeners still behind it.
       */
      public function webHome() : void
      {
         this.webLeaving = false;
         this.webInGame = false;
         Preloader.webOnBreak = false;
         var game:Game = this.findGame();
         if(game != null)
         {
            // the level goes, the game stays: the next playtest is a level in
            // the clip that is already here, not a new clip on a new frame
            try
            {
               game.webIdle();
               Preloader.webOnBreak = true;
               Diag.note("web: game parked between runs");
               return;
            }
            catch(e:Error)
            {
               Diag.fail("web/home",e);
               Preloader.webOnBreak = false;
            }
         }
         try
         {
            this.gotoAndStop("menu_main");
         }
         catch(e2:Error)
         {
         }
         Diag.note("web: back on the menu");
      }

      /** The game on this clip, or null: there is one at most. */
      private function findGame() : Game
      {
         var i:int = this.numChildren - 1;
         while(i >= 0)
         {
            var child:DisplayObject = this.getChildAt(i);
            if(child is Game)
            {
               return child as Game;
            }
            i--;
         }
         return null;
      }

      /**
       * A level from the page, in the game this film already has.
       *
       * A film that has run a playtest keeps its game parked; asking that one
       * to start again is a level built in the clip that is already there.
       * Only the very first playtest has to open the game's frame.
       */
      public function startWebLevel() : void
      {
         var game:Game = this.findGame();
         if(game != null)
         {
            Preloader.webOnBreak = false;
            game.webStart();
            Diag.note("web: level started in the parked game");
            return;
         }
         try
         {
            this.gotoAndStop("game");
         }
         catch(e:Error)
         {
            Diag.fail("web/start",e);
         }
      }

      /** The editor failed to open: a plate that says why, and a way out. */
      private function showEditorError(param1:Error) : void
      {
         var old:Sprite = this.getChildByName("editorError") as Sprite;
         if(old != null)
         {
            removeChild(old);
         }
         var box:Sprite = new Sprite();
         box.name = "editorError";
         var shade:Shape = new Shape();
         shade.graphics.beginFill(0x000000,0.55);
         shade.graphics.drawRect(0,0,550,400);
         shade.graphics.endFill();
         box.addChild(shade);
         var panel:Shape = new Shape();
         Skin.plate(panel.graphics,55,130,440,140,16);
         box.addChild(panel);
         var title:PixLabel = new PixLabel("THE EDITOR COULD NOT OPEN",2,Skin.INK);
         title.x = 73;
         title.y = 142;
         box.addChild(title);
         var why:PixLabel = new PixLabel(PixelText.fit(param1 == null ? "NO REASON GIVEN" : param1.message,404,1),1,Skin.MUTED);
         why.x = 73;
         why.y = 170;
         box.addChild(why);
         var hint:PixLabel = new PixLabel("CTRL+ALT+D SHOWS THE REPORT -- THE MENU STILL WORKS",1,Skin.MUTED);
         hint.x = 73;
         hint.y = 186;
         box.addChild(hint);
         var ok:Sprite = new Sprite();
         var okShape:Shape = new Shape();
         Skin.chip(okShape.graphics,110,26,Skin.PAPER,4);
         ok.addChild(okShape);
         var okLabel:PixLabel = new PixLabel("CLOSE",1,Skin.INK,PixLabel.CENTER);
         okLabel.x = 55;
         okLabel.centreIn(26);
         ok.addChild(okLabel);
         ok.x = 73;
         ok.y = 222;
         ok.buttonMode = true;
         ok.mouseChildren = false;
         ok.addEventListener(MouseEvent.CLICK,function(param1:MouseEvent):void
         {
            if(box.parent != null)
            {
               box.parent.removeChild(box);
            }
         });
         box.addChild(ok);
         addChild(box);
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
         addEditorButton();
         addPlayedButton();
         addNameButton();
         addSearchButton();
         addExploreButton();
         this.watchMenuKeys();
      }

      /**
       * A way into the editor that cannot miss the mouse.
       *
       * The menu's chips are ordinary sprites and one of them -- LEVEL EDITOR
       * -- was being clicked with nothing happening and nothing written down,
       * which leaves the player no way to say what went wrong.  The keyboard
       * goes through the same stage the diary's own Ctrl+Alt+D does, so F2
       * (or Ctrl+E) opens the levels list from the menu whatever the mouse is
       * doing, and writes a line when it does.
       */
      private function watchMenuKeys() : void
      {
         if(this.menuKeysWatched)
         {
            return;
         }
         try
         {
            if(stage != null)
            {
               stage.addEventListener(KeyboardEvent.KEY_DOWN,this.onMenuKey);
               this.menuKeysWatched = true;
            }
         }
         catch(e:Error)
         {
            Diag.fail("menu keys",e);
         }
      }

      private function onMenuKey(param1:KeyboardEvent) : void
      {
         try
         {
            if(param1.keyCode != 113 && !(param1.ctrlKey && param1.keyCode == 69))
            {
               return;
            }
            if(this.currentFrame != 3 || this.aScreenIsOpen())
            {
               return;
            }
            Diag.note("key: editor");
            this.openLevelsScreen();
         }
         catch(e:Error)
         {
            Diag.fail("menu key",e);
         }
      }

      /** Is one of our own screens in front? Then a menu key is not for us. */
      private function aScreenIsOpen() : Boolean
      {
         return this.getChildByName("levelsScreen") != null || this.getChildByName("editorScreen") != null || this.getChildByName("playedScreen") != null || this.getChildByName("searchBox") != null || this.getChildByName("nameBox") != null;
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

