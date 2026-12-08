package movie_fla
{
   import com.midasplayer.KingAPI;
   import flash.display.MovieClip;
   import flash.display.SimpleButton;
   import flash.events.MouseEvent;
   import flash.text.TextField;
   
   public dynamic class PauseSprite_84 extends MovieClip
   {
      
      public var returnButton:SimpleButton;
      
      public var pauseText:TextField;
      
      public var backToMenuButton:SimpleButton;
      
      public var walkButton:SimpleButton;
      
      public var kingGamesButton:SimpleButton;
      
      public function PauseSprite_84()
      {
         super();
         addFrameScript(0,frame1);
      }
      
      public function returnButtonHandler(param1:MouseEvent) : void
      {
         (this.parent as Game).PressP();
      }
      
      internal function frame1() : *
      {
         stop();
         returnButton.addEventListener(MouseEvent.CLICK,returnButtonHandler);
         backToMenuButton.addEventListener(MouseEvent.CLICK,backToMenuButtonHandler);
         walkButton.addEventListener(MouseEvent.CLICK,walkButtonHandler);
         kingGamesButton.addEventListener(MouseEvent.CLICK,kingGamesButtonHandler);
      }
      
      public function kingGamesButtonHandler(param1:MouseEvent) : void
      {
         KingAPI.openOtherGamesLink();
      }
      
      public function walkButtonHandler(param1:MouseEvent) : void
      {
         KingAPI.openSignLink();
      }
      
      public function backToMenuButtonHandler(param1:MouseEvent) : void
      {
         (this.parent as Game).ExitGame();
      }
   }
}

