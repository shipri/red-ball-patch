package
{
   import flash.display.DisplayObjectContainer;
   import flash.events.Event;
   import flash.text.TextField;
   import flash.text.TextFormat;
   
   public class ClockDisp extends TextField
   {
      
      private static var instance:ClockDisp;
      
      private static var textRE:RegExp = /\{time\}/g;
      
      public static var lastLevelCompleted:int = 0;
      
      private var m_freeze:int = 0;
      
      private var m_deathDelay:int = 0;
      
      private var m_pause:Boolean = true;
      
      public var frames:int = 0;
      
      /**
       * The run's time in milliseconds, counted in steps of the world rather
       * than in wall clock: the physics steps once a frame, so a machine
       * dropping frames runs the level slower and must not be charged for it.
       */
      public var ms:int = 0;
      
      private var msF:Number = 0;
      
      private static const STEP_MS:Number = 1000 / 30;
      
      private var textTemplate:String = "Time: {time}";
      
      private var framerate:Number = 31;
      
      public function ClockDisp()
      {
         super();
         this.setSize(17);
         this.setFont("Consolas");
         this.autoSize = "left";
         this.selectable = false;
         this.addEventListener(Event.ENTER_FRAME,this.Update);
      }
      
      public static function getInstance() : ClockDisp
      {
         if(instance == null)
         {
            instance = new ClockDisp();
         }
         return instance;
      }
      
      public function attach(parent:DisplayObjectContainer, x:int, y:int) : void
      {
         this.x = x;
         this.y = y;
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
         parent.addChild(this);
      }
      
      private function Update(e:Event) : void
      {
         if(!this.m_pause)
         {
            ++this.frames;
            this.msF += STEP_MS;
            this.ms = Math.round(this.msF);
         }
         if(this.m_freeze == 0)
         {
            this.text = this.textTemplate.replace(textRE,this.cvt(this.ms));
         }
         else
         {
            --this.m_freeze;
            if(this.m_freeze == 0)
            {
               dispatchEvent(new Event("Counter"));
            }
         }
         if(this.m_deathDelay > 0)
         {
            --this.m_deathDelay;
            if(this.m_deathDelay == 0)
            {
               dispatchEvent(new Event("DeathCounter"));
            }
         }
      }
      
      public function setPosition(x:int, y:int) : *
      {
         this.x = x;
         this.y = y;
      }
      
      public function setFont(font:String) : *
      {
         var tf:TextFormat = new TextFormat();
         tf.size = this.defaultTextFormat.size;
         tf.font = font;
         tf.bold = true;
         tf.color = 0;
         this.defaultTextFormat = tf;
      }
      
      public function setSize(size:int) : *
      {
         var tf:TextFormat = new TextFormat();
         tf.size = size;
         tf.font = this.defaultTextFormat.font;
         this.defaultTextFormat = tf;
      }
      
      public function show() : *
      {
         this.visible = true;
      }
      
      public function hide() : *
      {
         this.visible = false;
      }
      
      public function Pause() : *
      {
         this.m_pause = true;
      }
      
      public function unpause() : *
      {
         this.m_pause = false;
      }
      
      public function Freeze(frames:int = -1) : *
      {
         this.m_freeze = frames;
      }
      
      public function unfreeze() : *
      {
         this.m_freeze = 0;
      }
      
      public function DeathDelay(frames:int) : *
      {
         this.m_deathDelay = frames;
      }
      
      /** Set the clock's time from outside, for a run that is being timed.
       */
      public function setMs(param1:int) : void
      {
         if(param1 < 0)
         {
            param1 = 0;
         }
         this.ms = param1;
         this.msF = param1;
      }
      
      public function reset() : void
      {
         this.frames = 0;
         this.ms = 0;
         this.msF = 0;
         this.m_freeze = 0;
         this.m_deathDelay = 0;
         this.m_pause = true;
         this.text = this.textTemplate.replace(textRE,this.cvt(this.ms));
      }
      
      public function setText(t:String) : *
      {
         this.textTemplate = t;
      }
      
      /** Milliseconds as mm:ss.mmm -- the time the board is given, to the ms. */
      private function cvt(f:int) : String
      {
         if(f <= 0)
         {
            return "00:00.000";
         }
         var minutes:int = int(f / 60000);
         var seconds:int = int(f / 1000) % 60;
         var millis:int = f % 1000;
         var out:String = (minutes < 10 ? "0" : "") + minutes + ":" + (seconds < 10 ? "0" : "") + seconds + ".";
         if(millis < 100)
         {
            out += "0";
         }
         if(millis < 10)
         {
            out += "0";
         }
         return out + millis;
      }
   }
}

