package
{
   import Box2D.Collision.b2ContactPoint;
   import Box2D.Dynamics.Contacts.b2ContactResult;
   import Box2D.Dynamics.b2Body;
   import Box2D.Dynamics.b2ContactListener;
   import flash.events.Event;
   import flash.media.SoundChannel;
   import flash.media.SoundTransform;
   
   public class MyContactListener extends b2ContactListener
   {
      
      private var transformBallDownSound:SoundTransform = new SoundTransform(0.6,0);
      
      private var ballDownSound:BallDownSound = new BallDownSound();
      
      private var ballDownSoundChannel:SoundChannel;
      
      public var playerContactBodies:Array = new Array();
      
      public function MyContactListener()
      {
         super();
      }
      
      override public function Add(param1:b2ContactPoint) : void
      {
         var _loc2_:b2Body = param1.shape1.GetBody();
         var _loc3_:b2Body = param1.shape2.GetBody();
         if(_loc2_.m_userData is PlayerBox)
         {
            playerContactBodies.push(_loc3_);
         }
         if(_loc3_.m_userData is PlayerBox)
         {
            playerContactBodies.push(_loc2_);
         }
      }
      
      private function ballDownSoundCompleteHandler(param1:Event) : void
      {
         ballDownSoundChannel = null;
      }
      
      override public function Remove(param1:b2ContactPoint) : void
      {
         var _loc2_:b2Body = param1.shape1.GetBody();
         var _loc3_:b2Body = param1.shape2.GetBody();
         if(_loc2_.m_userData is PlayerBox && playerContactBodies.indexOf(_loc3_) != -1)
         {
            playerContactBodies.splice(_loc3_,1);
         }
         if(_loc3_.m_userData is PlayerBox && playerContactBodies.indexOf(_loc2_) != -1)
         {
            playerContactBodies.splice(_loc2_,1);
         }
      }
      
      override public function Persist(param1:b2ContactPoint) : void
      {
      }
      
      override public function Result(param1:b2ContactResult) : void
      {
         var _loc2_:b2Body = param1.shape1.GetBody();
         var _loc3_:b2Body = param1.shape2.GetBody();
         if(Game.soundIs && (_loc2_.m_userData is PlayerBox || _loc3_.m_userData is PlayerBox))
         {
            if(param1.normalImpulse > 2)
            {
               if(!ballDownSoundChannel)
               {
                  ballDownSoundChannel = ballDownSound.play(0,1);
                  ballDownSoundChannel.soundTransform = transformBallDownSound;
                  ballDownSoundChannel.addEventListener(Event.SOUND_COMPLETE,ballDownSoundCompleteHandler);
               }
            }
         }
      }
   }
}

