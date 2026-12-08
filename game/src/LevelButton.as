package
{
   import flash.display.MovieClip;
   import flash.text.TextField;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   
   public class LevelButton extends MovieClip
   {
      
      private var levelNum:int;
      
      public var avaliable:Boolean;
      
      private var textNum:TextField;
      
      public function LevelButton(param1:int)
      {
         super();
         levelNum = param1;
         if(levelNum <= Preloader.levelsAvaiable)
         {
            avaliable = true;
            gotoAndStop(1);
         }
         else
         {
            avaliable = false;
            gotoAndStop(4);
         }
         textNum = new TextField();
         textNum.x = 1;
         textNum.y = 1;
         textNum.width = 25;
         textNum.height = 25;
         textNum.embedFonts = true;
         textNum.selectable = false;
         var _loc2_:TextFormat = new TextFormat("Kronika",14,0);
         _loc2_.align = TextFormatAlign.CENTER;
         textNum.defaultTextFormat = _loc2_;
         textNum.text = num.toString();
         this.mouseChildren = false;
         addChild(textNum);
      }
      
      public function get num() : int
      {
         return levelNum;
      }
   }
}

