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
         }
         if(this.m_freeze == 0)
         {
            this.text = this.textTemplate.replace(textRE,this.cvt(this.frames));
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
      
      public function reset() : void
      {
         this.frames = 0;
         this.m_freeze = 0;
         this.m_deathDelay = 0;
         this.m_pause = true;
         this.text = this.textTemplate.replace(textRE,this.cvt(this.frames));
      }
      
      public function setText(t:String) : *
      {
         this.textTemplate = t;
      }
      
      private function cvt(f:int) : String
      {
         if(f <= 0)
         {
            return "00:00.000";
         }
         var out:String = "";
         out += f / (60 * this.framerate) < 10 ? "0" : "";
         out += int(f / (60 * this.framerate));
         out += ":";
         f %= 60 * this.framerate;
         out += f / this.framerate < 10 ? "0" : "";
         out += int(f / this.framerate);
         out += ".";
         f %= this.framerate;
         return out + (f / this.framerate).toFixed(3).substr(2);
      }
   }
}

