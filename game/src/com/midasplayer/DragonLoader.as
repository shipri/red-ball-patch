package com.midasplayer
{
   import fl.transitions.Tween;
   import fl.transitions.TweenEvent;
   import fl.transitions.easing.*;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import flash.media.Sound;
   import flash.utils.setTimeout;
   
   public class DragonLoader extends MovieClip
   {
      
      public static var LAUNCH_GAME:String = "launchGame";
      
      public var m_fireLogoClip:MovieClip;
      
      private var oldFrameRate:int;
      
      private var m_glimmerTween:Tween;
      
      public var mcPlayBtn:MovieClip;
      
      public var fireLogoHolder:MovieClip;
      
      private var m_dragonClip:MovieClip;
      
      private var m_bg:Sprite;
      
      public var m_bannedSign:MovieClip;
      
      private var m_fireLogoTween:Tween;
      
      private var m_glimmer:MovieClip;
      
      private var m_playBtnTween:Tween;
      
      private var m_sndBell:Sound;
      
      public var bannedSign:MovieClip;
      
      public var m_playBtn:MovieClip;
      
      public function DragonLoader()
      {
         super();
         this.x = this.y = 0;
         m_bannedSign = bannedSign;
         m_bannedSign.bg.width = stage.stageWidth;
         m_bannedSign.bg.height = stage.stageHeight;
         m_bannedSign.alpha = 0;
         m_bannedSign.addEventListener(MouseEvent.CLICK,onMainMovie);
         m_bannedSign.buttonMode = true;
         m_fireLogoClip = fireLogoHolder;
         m_fireLogoClip.x = m_bannedSign.bg.width - m_fireLogoClip.width - 90;
         m_fireLogoClip.y = m_bannedSign.bg.height / 2 - m_fireLogoClip.height / 2 - 60;
         m_fireLogoClip.visible = false;
         m_fireLogoClip.stop();
         m_dragonClip = new mcDragon();
         m_dragonClip.name = "dragon";
         m_dragonClip.x = m_bannedSign.bg.width - m_dragonClip.width;
         m_dragonClip.y = m_bannedSign.bg.height / 2 - m_dragonClip.height / 2;
         m_dragonClip.stop();
         m_playBtn = mcPlayBtn;
         m_playBtn.buttonMode = true;
         m_playBtn.alpha = 0;
         m_sndBell = new sfxBell();
      }
      
      public function destroy() : void
      {
         m_playBtn.removeEventListener(MouseEvent.ROLL_OVER,btnOver);
         m_playBtn.removeEventListener(MouseEvent.ROLL_OUT,btnOut);
         m_playBtn.removeEventListener(MouseEvent.MOUSE_DOWN,btnDown);
         m_playBtn.removeEventListener(MouseEvent.MOUSE_UP,launchGame);
         if(m_fireLogoTween != null)
         {
            m_fireLogoTween.removeEventListener(TweenEvent.MOTION_FINISH,logoInPlace);
            m_fireLogoTween = null;
         }
         var _loc1_:Sprite = this.parent.getChildByName("clickBg") as Sprite;
         this.parent.removeChild(_loc1_);
         this.parent.removeChild(this);
      }
      
      public function launchGame(param1:Event) : void
      {
         root.stage.frameRate = oldFrameRate;
         trace(LAUNCH_GAME);
         this.dispatchEvent(new Event(LAUNCH_GAME));
      }
      
      public function showBannedScreen() : void
      {
         m_bannedSign.alpha = 1;
      }
      
      public function playLoaderMovie() : void
      {
         this.addChild(m_dragonClip);
         this.setChildIndex(m_dragonClip,0);
         m_dragonClip.addEventListener(Event.ENTER_FRAME,animationDone);
         m_dragonClip.play();
      }
      
      private function logoVisible(param1:Event) : void
      {
         if(m_fireLogoClip.currentFrame == m_fireLogoClip.totalFrames)
         {
            m_fireLogoClip.removeEventListener(Event.ENTER_FRAME,logoVisible);
            m_playBtnTween = new Tween(m_playBtn,"alpha",None.easeNone,0,1,0.5,true);
            m_glimmer = new mcGlimmer();
            m_glimmer.x = m_fireLogoClip.x - m_glimmer.width;
            m_glimmer.y = m_fireLogoClip.y + 112;
            this.addChild(m_glimmer);
            setTimeout(onGlimmerTmr,1000,null);
         }
      }
      
      public function init(param1:String, param2:String = "") : void
      {
         if(param2 != "")
         {
            MochiBot.track(this,param2);
         }
         oldFrameRate = root.stage.frameRate;
         root.stage.frameRate = 30;
         if(KingAPI.banned)
         {
            showBannedScreen();
         }
         else if(KingAPI.isHome)
         {
            launchGame(null);
         }
         else
         {
            playLoaderMovie();
         }
      }
      
      private function btnOut(param1:MouseEvent) : void
      {
         m_playBtn.gotoAndStop("idle");
      }
      
      private function btnDown(param1:MouseEvent) : void
      {
         m_playBtn.gotoAndStop("down");
      }
      
      private function glimmerDone(param1:Event) : void
      {
         m_glimmerTween.removeEventListener(TweenEvent.MOTION_FINISH,glimmerDone);
         this.removeChild(m_glimmer);
      }
      
      public function onMainMovie(param1:MouseEvent) : void
      {
         KingAPI.openLoaderMovieLink();
      }
      
      private function btnOver(param1:MouseEvent) : void
      {
         m_playBtn.gotoAndStop("over");
      }
      
      public function animationDone(param1:Event) : void
      {
         if(m_dragonClip.currentFrame == 80)
         {
            m_fireLogoClip.visible = true;
            m_fireLogoClip.play();
            m_fireLogoTween = new Tween(m_fireLogoClip,"x",Regular.easeOut,m_fireLogoClip.x,stage.width / 2 - m_dragonClip.width / 2 - 51,1,true);
            m_fireLogoTween.addEventListener(TweenEvent.MOTION_FINISH,logoInPlace);
         }
         if(m_dragonClip.currentFrame == m_dragonClip.totalFrames)
         {
            m_dragonClip.removeEventListener(Event.ENTER_FRAME,animationDone);
            m_dragonClip.stop();
            m_playBtn.x = stage.width / 2 - m_playBtn.width / 2;
            m_playBtn.y = m_fireLogoClip.y + 210;
            m_playBtn.addEventListener(MouseEvent.ROLL_OVER,btnOver);
            m_playBtn.addEventListener(MouseEvent.ROLL_OUT,btnOut);
            m_playBtn.addEventListener(MouseEvent.MOUSE_DOWN,btnDown);
            m_playBtn.addEventListener(MouseEvent.MOUSE_UP,launchGame);
         }
      }
      
      private function logoInPlace(param1:Event) : void
      {
         m_fireLogoClip.addEventListener(Event.ENTER_FRAME,logoVisible);
      }
      
      private function onGlimmerTmr(param1:Event) : void
      {
         var _loc2_:Number = m_fireLogoClip.x - m_glimmer.width;
         var _loc3_:Number = m_fireLogoClip.x + m_fireLogoClip.width - 80;
         m_glimmerTween = new Tween(m_glimmer,"x",None.easeNone,_loc2_,_loc3_,0.5,true);
         m_glimmerTween.addEventListener(TweenEvent.MOTION_FINISH,glimmerDone);
         m_sndBell.play();
      }
   }
}

