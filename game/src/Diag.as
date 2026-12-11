package
{
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.events.Event;
   import flash.events.KeyboardEvent;
   import flash.system.Capabilities;
   import flash.system.System;
   import flash.text.TextField;
   import flash.text.TextFormat;
   import flash.ui.Keyboard;

   /**
    * A report you can call up in a player that is misbehaving.
    *
    * The game notes what it does at startup (the constructor, the save file,
    * which frame scripts ran, the first exception) and keeps the last few
    * lines.  Nothing is drawn until it is asked for: Ctrl+Alt+D, or the
    * flashvar `diag=1` in an embed, puts the report in the top-left corner,
    * with the timeline frame it is on, so a stuck player can be read off the
    * screen instead of guessed at.
    */
   public class Diag
   {
      public static var enabled:Boolean = false;

      /** How many levels this film has built: one per run, all being well. */
      public static var built:int = 0;

      private static var root:DisplayObject;
      private static var tf:TextField;
      private static var lines:Array;
      private static var failure:String;

      /** Record what happened; costs a few strings, draws nothing. */
      public static function note(param1:String) : void
      {
         try
         {
            if(lines == null)
            {
               lines = [];
            }
            lines.push(param1);
            try
            {
               // A page cannot read this until the film answers, and a film
               // whose start-up was cut short never answers -- so the line
               // also goes to the player's own console, where it survives the
               // film being killed mid-script.
               trace("[rb] " + param1);
            }
            catch(thrown:Error)
            {
            }
            if(lines.length > 12)
            {
               lines.shift();
            }
            if(enabled)
            {
               render();
            }
         }
         catch(e:Error)
         {
         }
      }

      /** Everything noted so far, and the first failure, as one string. */
      public static function report() : String
      {
         var out:String = failure == null ? "" : failure + "\n";
         // what a game that gets slower looks like from inside: how many
         // levels this film has built, and how big the player has grown
         try
         {
            out += "levels built " + Diag.built + ", memory " + System.totalMemory + "KB\n";
         }
         catch(eMem:Error)
         {
            out += "levels built " + Diag.built + "\n";
         }
         if(lines != null)
         {
            var i:int = 0;
            while(i < lines.length)
            {
               out += String(lines[i]) + "\n";
               i++;
            }
         }
         return out;
      }

      public static function fail(param1:String, param2:Error) : void
      {
         failure = param1 + ": " + (param2 == null ? "?" : param2.message);
         note("!! " + failure);
      }

      /** The first few frames of a stack trace, on one line. */
      public static function stack(param1:Error) : void
      {
         try
         {
            var t:String = param1 == null ? null : param1.getStackTrace();
            if(t == null || t.length == 0)
            {
               note("no stack");
               return;
            }
            var parts:Array = t.split("\n");
            var i:int = 0;
            var line:String = "";
            while(i < parts.length && i < 3)
            {
               var bit:String = String(parts[i]).replace(/^\s*at\s+/,"");
               if(bit.length > 0)
               {
                  line += (line.length == 0 ? "" : " <- ") + bit;
               }
               i++;
            }
            note(line);
         }
         catch(e:Error)
         {
            note("stack failed: " + e.message);
         }
      }

      public static function init(param1:DisplayObject) : void
      {
         root = param1;
         note("ctor");
         try
         {
            note("player " + Capabilities.version + " " + Capabilities.playerType);
         }
         catch(ev:Error)
         {
         }
         try
         {
            note("url " + param1.loaderInfo.loaderURL);
         }
         catch(e:Error)
         {
         }
         try
         {
            if(param1.stage != null)
            {
               param1.stage.addEventListener(KeyboardEvent.KEY_DOWN,onKey);
            }
         }
         catch(e2:Error)
         {
         }
         try
         {
            var v:Object = param1.loaderInfo.parameters.diag;
            if(v != null && String(v) != "0" && String(v) != "")
            {
               show();
            }
         }
         catch(e3:Error)
         {
         }
      }

      public static function show() : void
      {
         if(enabled || root == null)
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
            (root as DisplayObjectContainer).addChild(tf);
            enabled = true;
            render();
         }
         catch(e:Error)
         {
            failure = "diag: " + e.message;
         }
      }

      private static function onKey(param1:KeyboardEvent) : void
      {
         if(param1.ctrlKey && param1.altKey && param1.keyCode == 68)
         {
            show();
         }
      }

      private static function render() : void
      {
         try
         {
            if(tf == null || tf.parent == null)
            {
               return;
            }
            var f:Object = (tf.parent as Object).currentFrame;
            var t:Object = (tf.parent as Object).totalFrames;
            tf.text = "frame " + f + "/" + t + "\n" + (lines == null ? "" : lines.join("\n"));
            tf.parent.setChildIndex(tf,tf.parent.numChildren - 1);
         }
         catch(e:Error)
         {
            failure = "diag: " + e.message;
         }
      }
   }
}
