package Levels
{
   import Box2D.Dynamics.b2Body;
   import flash.display.MovieClip;
   import flash.events.Event;
   
   public class Level_5 extends Level
   {
      
      public var jumpPlatform:MovieClip;
      
      public var firstPlatform:MovieClip;
      
      public var greenCheck:MovieClip;
      
      public var checkPoint0:MovieClip;
      
      public var mainPlatform:MovieClip;
      
      public var blueCheck:MovieClip;
      
      public var littleBall:MovieClip;
      
      public var greenPlatform:MovieClip;
      
      public var blueBarier:MovieClip;
      
      public var bigBall:MovieClip;
      
      public var levelAim:MovieClip;
      
      public var backGroundMC:MovieClip;
      
      public var rightBarier:MovieClip;
      
      private var greenPlatformBody:b2Body;
      
      private var blueBarierBody:b2Body;
      
      public function Level_5()
      {
         super();
         id = 5;
         CreateBody("firstPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[298.45,0],[298.45,0.3],[0,20],[0,0]],[[298.45,0.3],[300,0.3],[300,20],[0,20]]]);
         blueBarierBody = CreateBody("blueBarier","Polygon",0,defaultFriction,defaultRestitution,[[[0,0],[10,0],[10,100],[0,100]]]);
         CreateBody("mainPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[594.9,0],[594.9,136],[0,136],[0,116],[195.95,0]]]);
         CreateBody("rightBarier","Polygon",0,defaultFriction,defaultRestitution,[[[0,0],[30,0],[1.05,251],[0,251]],[[1.05,251],[30,0],[30,251.95],[1.05,251.95]]]);
         CreateBody("jumpPlatform","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[226.95,0],[226.95,7],[0,7],[0,0]]]);
         greenPlatformBody = CreateBody("greenPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[85,0],[85,15],[0,15],[0,0]]]);
         CreateBody("littleBall","Circle",defaultDensity,defaultFriction,defaultRestitution,[13]);
         CreateBody("bigBall","Circle",2 * defaultDensity,defaultFriction,defaultRestitution,[83.5]);
         blueCheck.stop();
         greenCheck.stop();
      }
      
      private function checkBoxSoundCompleteHandler(param1:Event) : void
      {
         checkBoxSoundChannel = null;
      }
      
      override public function Update(param1:Event) : void
      {
         super.Update(param1);
         if(playerBox.y > 650)
         {
            if(playerBox.IsLive())
            {
               PlayerDie();
            }
         }
         if(Boolean(playerBox.hitTestObject(blueCheck)) && blueCheck.currentFrame == 1)
         {
            blueCheck.gotoAndStop(2);
            DestroyBody(blueBarierBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
         if(Boolean(playerBox.hitTestObject(greenCheck)) && greenCheck.currentFrame == 1)
         {
            greenCheck.gotoAndStop(2);
            DestroyBody(greenPlatformBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.soundTransform = transformCheckBoxSound;
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
      }
   }
}

