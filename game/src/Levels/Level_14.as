package Levels
{
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.Joints.b2PrismaticJointDef;
   import Box2D.Dynamics.Joints.b2RevoluteJointDef;
   import Box2D.Dynamics.b2Body;
   import flash.display.MovieClip;
   import flash.events.Event;
   
   public class Level_14 extends Level
   {
      
      public var firstPlatform:MovieClip;
      
      public var checkPoint0:MovieClip;
      
      public var checkPoint1:MovieClip;
      
      public var floor:MovieClip;
      
      public var blueCheck:MovieClip;
      
      public var movePlatform1:MovieClip;
      
      private var movePlatform1Body:b2Body;
      
      public var checkPlat:MovieClip;
      
      public var killRollBall:MovieClip;
      
      private var killRollGo:Boolean = false;
      
      public var catapult:MovieClip;
      
      public var levelAim:MovieClip;
      
      public var finishPlat:MovieClip;
      
      public var barier:MovieClip;
      
      public var backGroundMC:MovieClip;
      
      public var catapultOpora:MovieClip;
      
      public var catapultPlat:MovieClip;
      
      public var bluePlat:MovieClip;
      
      private var bluePlatBody:b2Body;
      
      private var drop1Body:b2Body;
      
      private var movePlatform1BodyDirection:int;
      
      public var ball40:MovieClip;
      
      public var dropPlat:MovieClip;
      
      private var killRollBallBody:b2Body;
      
      public function Level_14()
      {
         var _loc3_:b2PrismaticJointDef = null;
         super();
         id = 14;
         CreateBody("firstPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[140,10],[-110,10],[-110,-10],[140,-10]]]);
         movePlatform1Body = CreateBody("movePlatform1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-60,-5.35],[-52.1,-17.1],[-52.1,-5],[-60,5]],[[60,5],[-60,5],[-52.1,-5],[60,-5]]]);
         CreateBody("catapultPlat","Polygon",0,defaultFriction,defaultRestitution,[[[94.8,-44],[247.5,-44],[-16.1,-12.95]],[[-247.5,-12.95],[-16.1,-12.95],[-247.5,44]],[[-16.1,-12.95],[247.5,-44],[247.5,44],[-247.5,44]]]);
         CreateBody("ball40","Circle",2,0.2,defaultRestitution,[45]);
         var _loc1_:b2Body = CreateBody("catapultOpora","Polygon",0,defaultFriction,defaultRestitution,[[[-0.25,-4.75],[18.25,24.75],[-18.25,24.75]]]);
         var _loc2_:b2Body = CreateBody("catapult","Polygon",0.5,defaultFriction,defaultRestitution,[[[-72.05,-16.75],[-71.3,-10.4],[-77.25,-16.75]],[[-71.3,-10.4],[-69.4,-5.75],[-70.25,1],[-74.25,-3.65],[-76.55,-10.1],[-77.25,-16.75]],[[-70.25,1],[-69.4,-5.75],[-65.15,-3],[-65,3]],[[54.4,3],[-65,3],[-46.65,-3],[54.4,-3]],[[-46.65,-3],[-65,3],[-53.8,-3],[-44.1,-7.1]],[[-42.6,-11.9],[-44.1,-7.1],[-47.15,-13.55],[-47.15,-17],[-41.9,-17]],[[-47.15,-13.55],[-44.1,-7.1],[-48.15,-9.7]],[[-48.15,-9.7],[-44.1,-7.1],[-50.25,-5.75]],[[-50.25,-5.75],[-44.1,-7.1],[-53.8,-3]],[[-53.8,-3],[-65,3],[-60,-2.25]],[[-60,-2.25],[-65,3],[-65.15,-3]]]);
         CreateBody("floor","Polygon",0,defaultFriction,defaultRestitution,[[[-199.9,9],[-199.9,-9],[257.1,-9],[257.1,9]]]);
         bluePlatBody = CreateBody("bluePlat","Polygon",0,defaultFriction,defaultRestitution,[[[-44.8,-5],[39.05,-5],[47.6,5],[-44.8,5]],[[39.05,-5],[39.05,-17.3],[47.6,-4.9],[47.6,5]]]);
         CreateBody("checkPlat","Polygon",0,defaultFriction,defaultRestitution,[[[158,-10],[158,10],[-62,10],[-62,-10]]]);
         drop1Body = CreateBody("dropPlat","Polygon",0,defaultFriction,defaultRestitution,[[[-62,5],[-62,-5],[62,-5],[62,5]]]);
         CreateBody("finishPlat","Polygon",0,defaultFriction,defaultRestitution,[[[79.9,-10],[162.5,-10],[162.5,83.5],[17.9,27.1]],[[-135.25,27.1],[17.9,27.1],[162.5,83.5],[-118.25,59.5]],[[-250.45,59.5],[-118.25,59.5],[162.5,83.5],[-250.45,79.5]]]);
         killRollBallBody = CreateBody("killRollBall","Circle",defaultDensity,defaultFriction,defaultRestitution,[50]);
         CreateBody("barier","Polygon",0,defaultFriction,defaultRestitution,[[[0,0],[20,0],[20,50],[0,50]]]);
         _loc3_ = new b2PrismaticJointDef();
         var _loc4_:b2RevoluteJointDef = new b2RevoluteJointDef();
         _loc3_.Initialize(movePlatform1Body,m_ground,movePlatform1Body.GetWorldCenter(),new b2Vec2(0,1));
         _loc3_.enableLimit = false;
         _loc3_.enableMotor = false;
         m_world.CreateJoint(_loc3_);
         movePlatform1BodyDirection = 1;
         _loc4_.Initialize(_loc2_,_loc1_,_loc2_.GetPosition());
         m_world.CreateJoint(_loc4_);
         blueCheck.stop();
      }
      
      override public function Update(param1:Event) : void
      {
         super.Update(param1);
         if(playerBox.y > 750 || myContactListener.playerContactBodies.indexOf(killRollBallBody) != -1)
         {
            if(playerBox.IsLive())
            {
               PlayerDie();
            }
         }
         if(movePlatform1.y < 232)
         {
            movePlatform1BodyDirection = 1;
         }
         if(movePlatform1.y > 640)
         {
            movePlatform1BodyDirection = -1;
         }
         movePlatform1Body.SetLinearVelocity(new b2Vec2(0,3 * movePlatform1BodyDirection));
         if(Boolean(playerBox.hitTestObject(blueCheck)) && blueCheck.currentFrame == 1)
         {
            blueCheck.gotoAndStop(2);
            DestroyBody(bluePlatBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
         if(myContactListener.playerContactBodies.indexOf(drop1Body) != -1)
         {
            m_world.DestroyBody(drop1Body);
            drop1Body = CreateBody("dropPlat","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-62,5],[-62,-5],[62,-5],[62,5]]]);
         }
         if(playerBox.x > 1410 && !killRollGo)
         {
            killRollGo = true;
            killRollBallBody.ApplyImpulse(new b2Vec2(-5,0),killRollBallBody.GetPosition());
         }
      }
      
      private function checkBoxSoundCompleteHandler(param1:Event) : void
      {
         checkBoxSoundChannel = null;
      }
   }
}

