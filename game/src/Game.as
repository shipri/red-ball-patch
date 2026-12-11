package
{
   import King.com;
   import Levels.Level;
   import Levels.Level_1;
   import Levels.Level_10;
   import Levels.Level_11;
   import Levels.Level_12;
   import Levels.Level_13;
   import Levels.Level_14;
   import Levels.Level_15;
   import Levels.Level_16;
   import Levels.Level_17;
   import Levels.Level_2;
   import Levels.Level_3;
   import Levels.Level_4;
   import Levels.Level_5;
   import Levels.Level_6;
   import Levels.Level_7;
   import Levels.Level_8;
   import Levels.Level_9;
   import com.midasplayer.KingAPI;
   import flash.display.MovieClip;
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.KeyboardEvent;
   import flash.events.MouseEvent;
   import flash.media.SoundChannel;
   import flash.media.SoundMixer;
   import flash.media.SoundTransform;
   import flash.text.TextField;
   import flash.text.TextFormat;
   
   public class Game extends Sprite
   {
      
      public static var scoreAvailable:Boolean;
      
      public static var scoreKills:int = 0;
      
      public static const stageHeight:Number = 400;
      
      public static const stageWidth:Number = 550;
      
      public static var soundIs:Boolean = true;
      
      private var gameLoop1:GameLoop1;
      
      private var gameLoop1Channel:SoundChannel;
      
      public var pauseSprite:MovieClip;
      private var boardButton:Sprite;
      private var boardScreen:Sprite;
      private var replayBar:Sprite;
      private var noticeStrip:Shape;
      private var noticeLabel:PixLabel;
      
      public var quitText:MovieClip;
      
      public var scoreText:TextField;
      
      public var m_currLevel:Level;
      
      private var beforePauseSoundIs:Boolean;
      
      private var loopPosition:Number = 0;
      
      private var rpcDeaths:int = 0;
      
      private var rpcStart:Number = 0;
      
      private var transformGameLoop1:SoundTransform;
      
      public var menuButton:TextField;
      
      private var quitSprite:Sprite;
      
      private var wasInPause:Boolean;
      
      public var soundCheck:SoundCheck;
      
      public var kingGameButton:com;
      
      private var pause:Boolean;

      /** The level number the editor's own levels play as. */
      public static const EDITOR_LEVEL:int = 100;

      private var editorButton:Sprite;
      
      private var m_currId:int = 1;
      
      private var entered:int = 1;
      
      public var gttext:TextField = new TextField();
      
      public var timerH:Number;
      
      public function Game()
      {
         Level.beginFlag = true;
         Level.fullRunFlag = false;
         var tf:TextFormat = new TextFormat();
         tf.size = 17;
         tf.font = "Consolas";
         tf.bold = true;
         tf.color = 0;
         this.gttext.defaultTextFormat = tf;
         this.gttext.x = 30;
         this.gttext.y = 58;
         this.gttext.autoSize = "left";
         this.gttext.selectable = false;
         this.addChild(this.gttext);
         ClockDisp.getInstance().attach(this,30,29);
         this.gameLoop1 = new GameLoop1();
         this.transformGameLoop1 = new SoundTransform(1,0);
         super();
         DiscordRPC.start(this);
         this.m_currId = Preloader.startLevelNum;
         if(m_currId == 1 || m_currId != ClockDisp.lastLevelCompleted + 1)
         {
            this.entered = Preloader.startLevelNum;
            ClockDisp.lastLevelCompleted = 0;
            ClockDisp.getInstance().reset();
            if(this.entered != 1 && this.entered != EDITOR_LEVEL)
            {
               ClockDisp.getInstance().unpause();
            }
         }
         this.SetLevel(this.m_currId);
         addEventListener(Event.ENTER_FRAME,this.Update);
         Preloader.stageLink.addEventListener(KeyboardEvent.KEY_DOWN,this.KeyDownHandler);
         this.pauseSprite.visible = false;
         this.buildEditorButton();
         this.quitSprite = getChildByName("quitText") as Sprite;
         this.quitSprite.visible = false;
         addEventListener(Event.DEACTIVATE,this.deactivateHandler);
         addEventListener(Event.ACTIVATE,this.activateHandler);
         this.SetSound(Game.soundIs);
         this.soundCheck.addEventListener(MouseEvent.CLICK,this.onCheckSoundHandler);
         this.menuButton.addEventListener(MouseEvent.CLICK,this.onMenuButtonHandler);
         this.kingGameButton.addEventListener(MouseEvent.CLICK,this.kingClickHandler);
      }
      
      /**
       * The way back from a playtest: only a level the editor built gets this
       * button, and only while the game is paused.
       */
      private function buildEditorButton() : void
      {
         if(this.m_currId != EDITOR_LEVEL)
         {
            return;
         }
         // the way back to the level, and its board: the same glossy chips the
         // menu is made of, sized by the words they carry
         var wide:Number = Math.ceil(PixLabel.widthOf("BACK TO EDITOR",1)) + 26;
         var x:Number = Math.round((550 - wide) / 2);
         this.editorButton = this.pauseChip("backToEditor",x,322,wide,"BACK TO EDITOR",0x1B6B36);
         this.boardButton = this.pauseChip("boardButton",x,290,wide,"LEADERBOARD  L",0x24313C);
      }

      /** One of the pause screen's buttons: a chip, a word, a click. */
      private function pauseChip(param1:String, param2:Number, param3:Number, param4:Number, param5:String, param6:uint) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         Skin.chip(g.graphics,param4,26,Skin.of(param6),5);
         s.addChild(g);
         var l:PixLabel = new PixLabel(param5,1,Skin.PAPER,PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.centreIn(26);
         l.name = "label";
         s.addChild(l);
         s.x = param2;
         s.y = param3;
         s.name = param1;
         s.buttonMode = true;
         s.mouseChildren = false;
         s.visible = false;
         if(param1 == "backToEditor")
         {
            s.addEventListener(MouseEvent.CLICK,this.backToEditorHandler);
         }
         else
         {
            s.addEventListener(MouseEvent.CLICK,this.boardButtonHandler);
         }
         addChild(s);
         return s;
      }

      /**
       * A line at the bottom of the play area: what became of the run.  Made
       * fresh each time, because a pixel label is drawn once from its text.
       */
      public function notice(param1:String, param2:uint = 0xE8EEF2) : void
      {
         this.clearNotice();
         // a strip of paper across the foot of the level, ruled in ink along
         // its top edge and lettered the way the game letters everything
         var strip:Shape = new Shape();
         strip.graphics.lineStyle(3,Skin.EDGE,1);
         strip.graphics.beginFill(Skin.PAPER,1);
         strip.graphics.drawRect(-2,378,554,32);
         strip.graphics.endFill();
         this.noticeStrip = strip;
         addChild(strip);

         var text:String = PixelText.fit(String(param1).toUpperCase(),520,1);
         var label:PixLabel = new PixLabel(text,1,Skin.ink(param2),PixLabel.CENTER);
         label.name = "noticeLabel";
         label.x = 275;
         label.y = 385;
         this.noticeLabel = label;
         addChild(label);

         setChildIndex(strip,this.numChildren - 1);
         setChildIndex(label,this.numChildren - 1);
      }

      public function clearNotice() : void
      {
         if(this.noticeLabel != null)
         {
            if(this.noticeLabel.parent != null)
            {
               this.noticeLabel.parent.removeChild(this.noticeLabel);
            }
            this.noticeLabel = null;
         }
         if(this.noticeStrip != null)
         {
            if(this.noticeStrip.parent != null)
            {
               this.noticeStrip.parent.removeChild(this.noticeStrip);
            }
            this.noticeStrip = null;
         }
      }

      private function boardButtonHandler(param1:MouseEvent) : void
      {
         this.openBoard();
      }

      /**
       * The board, over a paused run: every run on this level, each with a
       * replay to watch.  Reachable with L, and from the pause screen.
       */
      public function openBoard() : void
      {
         if(this.m_currId != EDITOR_LEVEL || this.boardScreen != null)
         {
            return;
         }
         if(!this.pause)
         {
            this.SetPause(true);
         }
         var self:Game = this;
         // A map that was never published has no board anywhere but this
         // machine, so there is nothing to ask: it gets the local one, which
         // is the best time this copy of the game has on this map.
         if(!Published.isPublished())
         {
            var local:Sprite = new LocalBoardScreen(Published.playingName,Published.levelKey(),"",function():void
            {
               self.closeBoard();
            });
            this.boardScreen = local;
            addChild(local);
            setChildIndex(local,this.numChildren - 1);
            return;
         }
         // a published level's runs are filed under its number, so that is
         // the board to ask for -- the code would ask for a different one
         var screen:Sprite = new RanksScreen(Published.levelKey(),function(param1:Array):void
         {
            self.startReplay(param1);
         },function():void
         {
            self.closeBoard();
         },"LEADERBOARD  ESC BACK TO THE RUN",function(param1:Object):void
         {
            self.startRace(param1);
         },Published.playingName);
         this.boardScreen = screen;
         addChild(screen);
         setChildIndex(screen,this.numChildren - 1);
      }

      private function closeBoard() : void
      {
         if(this.boardScreen == null)
         {
            return;
         }
         if(this.boardScreen.parent != null)
         {
            this.boardScreen.parent.removeChild(this.boardScreen);
         }
         this.boardScreen = null;
      }

      /**
       * Watch runs: the first is the world -- level rebuilt from its code, its
       * parts put back where it left them -- and the rest are balls that move
       * with it, so several runs can be seen at once.
       */
      private function startReplay(param1:Array) : void
      {
         this.closeBoard();
         if(param1 == null || param1.length == 0)
         {
            return;
         }
         Replay.watchEntry(param1[0]);
         Replay.startGhosts(param1);
         this.SetLevel(this.m_currId);
         this.SetPause(false);
      }

      /** Race a run: the level as it was run, with its ball alongside yours. */
      private function startRace(param1:Object) : void
      {
         this.closeBoard();
         if(param1 == null)
         {
            return;
         }
         Replay.stopWatching();
         Replay.stopGhosts();
         Replay.setLevelCode(String(param1.code));
         Replay.startGhosts([param1]);
         Replay.racing = true;
         this.SetLevel(this.m_currId);
         this.SetPause(false);
      }

      private function backToEditorHandler(param1:MouseEvent) : void
      {
         var parent:Object = this.parent;
         this.ExitGame();
         if(parent != null && parent is Preloader)
         {
            (parent as Preloader).openEditorScreen();
         }
      }

      private function KeyDownHandler(param1:KeyboardEvent) : void
      {
         switch(param1.keyCode)
         {
            case 80:
               this.PressP();
               break;
            case 82:
               if(!this.pause)
               {
                  this.SetLevel(this.m_currId);
                  if(this.m_currId == this.entered && Level.lastCheckNum == 0)
                  {
                     ClockDisp.getInstance().reset();
                     if(this.m_currId != 1 && this.m_currId != EDITOR_LEVEL)
                     {
                        ClockDisp.getInstance().unpause();
                     }
                     Level.beginFlag = true;
                  }
               }
               if(Game.scoreAvailable)
               {
                  ++Game.scoreKills;
                  this.scoreText.text = "Death: " + Game.scoreKills.toString();
               }
               break;
            case 76:
               if(this.boardScreen != null)
               {
                  this.closeBoard();
               }
               else
               {
                  this.openBoard();
               }
               break;
            case 27:
               if(this.boardScreen != null)
               {
                  this.closeBoard();
                  break;
               }
               if(Replay.isWatching())
               {
                  // stop watching: the level goes back to being a level, and
                  // stays paused where it is
                  Replay.stopWatching();
                  Replay.stopGhosts();
                  this.SetLevel(this.m_currId);
                  this.SetPause(true);
                  break;
               }
               if(Replay.racing)
               {
                  // stop racing: the run is over, the ghosts go
                  Replay.stopGhosts();
                  this.SetLevel(this.m_currId);
                  this.SetPause(true);
                  break;
               }
               this.PressEsc();
               break;
            case 89:
               if(this.quitSprite.visible)
               {
                  // a page playtest is not this game's own game: it is closed
                  // by the page, which puts the editor back in front -- going
                  // to this menu would leave the film on a menu the page is
                  // not showing
                  if(WebBridge.webRun)
                  {
                     WebBridge.leave();
                  }
                  else
                  {
                     this.ExitGame();
                  }
               }
               break;
            case 78:
               if(this.quitSprite.visible)
               {
                  this.m_currLevel.SetControl();
                  addEventListener(Event.ENTER_FRAME,this.Update);
                  this.m_currLevel.alpha = 1;
                  this.quitSprite.visible = false;
               }
         }
      }
      
      private function onCheckSoundHandler(param1:MouseEvent) : void
      {
         if(!this.pause)
         {
            soundIs = !soundIs;
            this.SetSound(soundIs);
         }
      }
      
      public function SetLevel(param1:int) : void
      {
         this.clearNotice();
         this.hideReplayBar();
         if(this.m_currLevel && this.m_currLevel.parent == this)
         {
            removeChild(this.m_currLevel);
         }
         this.m_currId = param1;
         this.rpcStart = new Date().time / 1000;
         if(Game.scoreAvailable)
         {
            this.scoreText.text = "Death: " + Game.scoreKills.toString();
         }
         else
         {
            this.scoreText.text = "";
         }
         switch(this.m_currId)
         {
            case 1:
               this.m_currLevel = new Level_1();
               break;
            case 2:
               this.m_currLevel = new Level_2();
               break;
            case 3:
               this.m_currLevel = new Level_3();
               break;
            case 4:
               this.m_currLevel = new Level_4();
               break;
            case 5:
               this.m_currLevel = new Level_5();
               break;
            case 6:
               this.m_currLevel = new Level_6();
               break;
            case 7:
               this.m_currLevel = new Level_7();
               break;
            case 8:
               this.m_currLevel = new Level_8();
               break;
            case 9:
               this.m_currLevel = new Level_9();
               break;
            case 10:
               this.m_currLevel = new Level_10();
               break;
            case 11:
               this.m_currLevel = new Level_11();
               break;
            case 12:
               this.m_currLevel = new Level_12();
               break;
            case 13:
               this.gttext.text = "";
               this.m_currLevel = new Level_13();
               break;
            case 14:
               this.m_currLevel = new Level_14();
               break;
            case 15:
               this.m_currLevel = new Level_15();
               break;
            case 16:
               this.m_currLevel = new Level_16();
               break;
            case 17:
               this.m_currLevel = new Level_17();
               break;
            case 100:
               this.m_currLevel = new CustomLevel();
         }
         addChildAt(this.m_currLevel,0);
         if(Replay.isWatching())
         {
            this.showReplayBar();
         }
         this.rpcPresence();
      }

      /** The transport and the keys of a watched run, over the level. */
      private function showReplayBar() : void
      {
         if(this.replayBar != null)
         {
            return;
         }
         var bar:ReplayBar = new ReplayBar(this);
         this.replayBar = bar;
         addChild(bar);
         setChildIndex(bar,this.numChildren - 1);
      }

      private function hideReplayBar() : void
      {
         if(this.replayBar == null)
         {
            return;
         }
         if(this.replayBar.parent != null)
         {
            this.replayBar.parent.removeChild(this.replayBar);
         }
         this.replayBar = null;
      }

      /**
       * Out of a replay, and into the board it was watched from: the level is
       * rebuilt as a level, paused, with its runs over it.
       */
      public function exitReplay() : void
      {
         if(!Replay.isWatching())
         {
            return;
         }
         Replay.stopWatching();
         Replay.stopGhosts();
         this.SetLevel(this.m_currId);
         this.SetPause(true);
         this.openBoard();
      }
      
      private function rpcPresence() : void
      {
         try
         {
            var label:String = "Level " + this.m_currId;
            try
            {
               var arr:Array = Preloader.names;
               if(arr != null && this.m_currId > 0 && this.m_currId < arr.length && arr[this.m_currId] != null)
               {
                  label = String(arr[this.m_currId]);
               }
            }
            catch(e1:Error)
            {
            }
            var line:String = this.pause ? "Paused" : "Deaths: " + this.rpcDeaths;
            DiscordRPC.setActivity(label,line,this.rpcStart);
         }
         catch(e:Error)
         {
         }
      }
      
      /**
       * The page has closed the playtest.
       *
       * The game stays exactly where it is: the level is let go -- its world,
       * its bodies, its sounds -- the clock stops ticking, and the clip waits,
       * invisible, for the next run.  Going back to the menu instead is what
       * makes a session slower: a new frame means a new game, and every one of
       * those carries a whole set of clips, sounds and listeners behind it.
       */
      public function webIdle() : void
      {
         this.removeEventListener(Event.ENTER_FRAME,this.Update);
         this.pause = true;
         this.quitSprite.visible = false;
         this.pauseSprite.visible = false;
         closeBoard();
         Replay.stopGhosts();
         Replay.stopWatching();
         if(this.m_currLevel != null && this.m_currLevel.parent == this)
         {
            removeChild(this.m_currLevel);
         }
         this.m_currLevel = null;
         try
         {
            SoundMixer.stopAll();
         }
         catch(e:Error)
         {
         }
         this.visible = false;
      }

      /**
       * The page has another level for the game it already has: build it here,
       * in the same clip, and start ticking again.
       */
      public function webStart() : void
      {
         this.visible = true;
         this.pause = false;
         this.quitSprite.visible = false;
         this.pauseSprite.visible = false;
         this.removeEventListener(Event.ENTER_FRAME,this.Update);
         this.m_currId = EDITOR_LEVEL;
         this.SetLevel(EDITOR_LEVEL);
         addEventListener(Event.ENTER_FRAME,this.Update);
      }

      public function PressEsc() : void
      {
         if(!this.pause)
         {
            if(!this.quitSprite.visible)
            {
               this.m_currLevel.OutControl();
               removeEventListener(Event.ENTER_FRAME,this.Update);
               this.m_currLevel.alpha = 0.5;
               this.setChildIndex(this.quitSprite,this.numChildren - 1);
               this.quitSprite.visible = true;
            }
            else
            {
               this.m_currLevel.SetControl();
               addEventListener(Event.ENTER_FRAME,this.Update);
               this.m_currLevel.alpha = 1;
               this.quitSprite.visible = false;
            }
         }
      }
      
      public function PressP() : void
      {
         if(!this.quitSprite.visible)
         {
            this.pause = !this.pause;
            this.SetPause(this.pause);
            this.rpcPresence();
         }
      }
      
      public function ExitGame() : void
      {
         DiscordRPC.clear();
         this.hideReplayBar();
         if(this.m_currLevel && this.m_currLevel.parent == this)
         {
            removeChild(this.m_currLevel);
         }
         if(this.gameLoop1Channel)
         {
            this.gameLoop1Channel.stop();
         }
         Level.lastCheckNum = 0;
         Level_7.redCheckLevel = false;
         Level_13.greenCheckLevel = false;
         Level_16.isStrelka = false;
         removeEventListener(Event.DEACTIVATE,this.deactivateHandler);
         removeEventListener(Event.ACTIVATE,this.activateHandler);
         removeEventListener(Event.ENTER_FRAME,this.Update);
         Preloader.stageLink.removeEventListener(KeyboardEvent.KEY_DOWN,this.KeyDownHandler);
         (this.parent as MovieClip).gotoAndStop("menu_main");
         soundIs = true;
      }
      
      private function deactivateHandler(param1:Event) : void
      {
         if(!this.quitSprite.visible)
         {
            if(!this.pause)
            {
               this.SetPause(true);
            }
            else
            {
               this.wasInPause = true;
            }
         }
      }
      
      private function kingClickHandler(param1:MouseEvent) : void
      {
         KingAPI.openSignLink();
      }
      
      private function SetPause(param1:Boolean) : void
      {
         this.pause = param1;
         if(this.pause)
         {
            this.m_currLevel.OutControl();
            removeEventListener(Event.ENTER_FRAME,this.Update);
            this.m_currLevel.alpha = 0.5;
            this.setChildIndex(this.pauseSprite,this.numChildren - 1);
            this.pauseSprite.visible = true;
            if(this.editorButton != null)
            {
               this.editorButton.visible = true;
               this.setChildIndex(this.editorButton,this.numChildren - 1);
            }
            if(this.boardButton != null)
            {
               this.boardButton.visible = true;
               this.setChildIndex(this.boardButton,this.numChildren - 1);
            }
            this.beforePauseSoundIs = soundIs;
            this.SetSound(false);
         }
         else
         {
            this.m_currLevel.SetControl();
            addEventListener(Event.ENTER_FRAME,this.Update);
            this.m_currLevel.alpha = 1;
            this.setChildIndex(this.pauseSprite,this.numChildren - 1);
            this.pauseSprite.visible = false;
            if(this.editorButton != null)
            {
               this.editorButton.visible = false;
            }
            if(this.boardButton != null)
            {
               this.boardButton.visible = false;
            }
            this.SetSound(this.beforePauseSoundIs);
            this.wasInPause = false;
         }
      }
      
      private function activateHandler(param1:Event) : void
      {
         if(!this.quitSprite.visible)
         {
            if(!this.wasInPause)
            {
               this.SetPause(false);
            }
         }
      }
      
      private function Update(param1:Event) : void
      {
         this.m_currLevel.Update(param1);
         if(this.m_currLevel.Win())
         {
            if(this.m_currId == EDITOR_LEVEL)
            {
               // a playtest that was won stays where it is: the celebration
               // plays, the line at the bottom says what became of the run,
               // and R restarts, L opens the board, P pauses
               return;
            }
            ++this.m_currId;
            Level.lastCheckNum = 0;
            if(this.m_currId < 13 || this.m_currId < 18 && KingAPI.isHome)
            {
               if(!Preloader.mySo.data.levelsAvaiable || Preloader.mySo.data.levelsAvaiable < this.m_currId)
               {
                  Preloader.mySo.data.levelsAvaiable = this.m_currId;
                  Preloader.mySo.flush(100);
                  Preloader.levelsAvaiable = this.m_currId;
               }
               this.SetLevel(this.m_currId);
            }
            else
            {
               if(this.m_currId == 18 && Game.scoreAvailable)
               {
                  if(!WebBridge.webRun)
                  {
                     KingAPI.submitScore(Game.scoreKills);
                  }
               }
               this.ExitGame();
            }
         }
         if(this.m_currLevel.Lose())
         {
            ++this.rpcDeaths;
            if(Game.scoreAvailable)
            {
               ++Game.scoreKills;
               this.scoreText.text = "Death: " + Game.scoreKills.toString();
            }
            this.SetLevel(this.m_currId);
         }
      }
      
      private function onMenuButtonHandler(param1:MouseEvent) : void
      {
         this.PressP();
      }
      
      private function SetSound(param1:Boolean) : void
      {
         soundIs = param1;
         if(soundIs)
         {
            this.soundCheck.gotoAndStop(1);
         }
         else
         {
            this.soundCheck.gotoAndStop(2);
         }
      }
   }
}

