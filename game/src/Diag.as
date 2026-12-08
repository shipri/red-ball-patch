package
{
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.events.Event;
   import flash.system.Capabilities;
   import flash.text.TextField;
   import flash.text.TextFormat;

   /**
    * A diagnostic build: the game draws what it is doing in the corner, so a
    * player it gets stuck in can be read off the screen (the timeline frame,
    * whether the constructor ran, whether the shared object opened, and the
    * first exception).
    *
    * Off in normal builds: `enabled` is false, every entry point returns at
    * once and nothing is added to the stage.
    */
   public class Diag
   {
      public static const enabled:Boolean = false;

      private static var tf:TextField;
      private static var lines:Array;
      private static var failure:String;

      public static function note(param1:String) : void
      {
         if(!enabled)
         {
            return;
         }
         try
         {
            if(lines == null)
            {
               lines = [];
            }
            lines.push(param1);
            if(lines.length > 9)
            {
               lines.shift();
            }
         }
         catch(e:Error)
         {
         }
      }

      public static function fail(param1:String, param2:Error) : void
      {
         if(!enabled)
         {
            return;
         }
         failure = param1 + ": " + (param2 == null ? "?" : param2.message);
         note("!! " + failure);
      }

      public static function init(param1:DisplayObject) : void
      {
         if(!enabled)
         {
            return;
         }
         try
         {
            var fmt:TextFormat = new TextFormat();
            fmt.size = 10;
            fmt.font = "Consolas";
            fmt.color = 0xFFFF00;
            tf = new TextField();
            tf.defaultTextFormat = fmt;
            tf.background = true;
            tf.backgroundColor = 0;
            tf.alpha = 0.7;
            tf.width = 550;
            tf.height = 150;
            tf.mouseEnabled = false;
            tf.selectable = false;
            tf.textColor = 0xFFFF00;
            tf.text = "diag";
            (param1 as DisplayObjectContainer).addChild(tf);
            param1.addEventListener(Event.ENTER_FRAME,Diag.tick);
            note("ctor");
            note("player " + Capabilities.version + " " + Capabilities.playerType);
            try
            {
               note("url " + param1.loaderInfo.loaderURL);
            }
            catch(e3:Error)
            {
            }
         }
         catch(e:Error)
         {
            failure = "diag init: " + e.message;
         }
      }

      private static function tick(param1:Event) : void
      {
         try
         {
            var obj:Object = param1.target;
            var f:Object = obj.currentFrame;
            var t:Object = obj.totalFrames;
            if(tf == null)
            {
               return;
            }
            tf.text = "frame " + f + "/" + t + "\n" + (lines == null ? "" : lines.join("\n"));
            if(tf.parent != null && tf.parent.numChildren > 0)
            {
               tf.parent.setChildIndex(tf,tf.parent.numChildren - 1);
            }
         }
         catch(e:Error)
         {
            failure = "diag tick: " + e.message;
         }
      }
   }
}
