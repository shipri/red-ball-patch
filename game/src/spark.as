package
{
   import flash.display.MovieClip;
   
   public dynamic class spark extends MovieClip
   {
      
      public function spark()
      {
         super();
         addFrameScript(22,frame23);
      }
      
      internal function frame23() : *
      {
         gotoAndStop("loop");
      }
   }
}

