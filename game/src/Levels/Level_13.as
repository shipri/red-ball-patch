package Levels
{
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.Joints.b2DistanceJointDef;
   import Box2D.Dynamics.Joints.b2PrismaticJointDef;
   import Box2D.Dynamics.b2Body;
   import flash.display.MovieClip;
   import flash.events.Event;
   
   public class Level_13 extends Level
   {
      
      public static var greenCheckLevel:Boolean = false;
      
      public var mainPlat:MovieClip;
      
      private var movePlat2BodyDirection:int;
      
      private var greenBarierBody:b2Body;
      
      public var movePlat1:MovieClip;
      
      public var pereval2:MovieClip;
      
      public var levelAim:MovieClip;
      
      private var killStar1Body:b2Body;
      
      public var movePlat2:MovieClip;
      
      private var killStar2Body:b2Body;
      
      private var ballI:int = 0;
      
      public var pereval:MovieClip;
      
      public var greenCheck:MovieClip;
      
      public var greenBarier:MovieClip;
      
      private var kingStarBody2:b2Body;
      
      public var checkPoint0:MovieClip;
      
      public var checkPoint1:MovieClip;
      
      public var checkPoint2:MovieClip;
      
      private var kingStarBody1:b2Body;
      
      public var kingStar1:MovieClip;
      
      private var movePlat1Body:b2Body;
      
      private var movePlat2Body:b2Body;
      
      private var kingStarBody3:b2Body;
      
      public var skyLeft:MovieClip;
      
      public var killStar1:MovieClip;
      
      public var killStar2:MovieClip;
      
      public var backGroundMC:MovieClip;
      
      private var movePlat1BodyDirection:int;
      
      public var skyRight:MovieClip;
      
      public function Level_13()
      {
         super();
         id = 13;
         CreateBody("mainPlat","Polygon",0,defaultFriction,defaultRestitution,[[[-208.5,-55],[-208.5,-34.05],[-268.45,-34.05],[-268.45,-55]],[[-695.55,11],[-624.5,11],[-695.55,29]],[[-624.5,11],[-268.45,-55],[-268.45,-34.05],[-622.5,29],[-695.55,29]]]);
         kingStarBody1 = CreateBody("kingStar1","Polygon",2 * defaultDensity,defaultFriction,defaultRestitution,[[[30.65,-67.7],[53,-53],[-18.6,-7.65],[-53.05,-53],[-28.3,-69.35],[-0.05,-75]],[[-75.05,0],[-18.6,-7.65],[-68.9,30.1]],[[-18.6,-7.65],[53,-53],[69.2,-27.7],[74.95,0],[67.9,28.8],[53,53.05],[30.3,67.25],[-0.05,75],[-27.65,68.1],[-53.05,53.05],[-68.9,30.1]]]);
         movePlat1Body = CreateBody("movePlat1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[65,-5],[65,5],[-65,5],[-65,-5]]]);
         movePlat2Body = CreateBody("movePlat2","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[65,-5],[65,5],[-65,5],[-65,-5]]]);
         CreateBody("skyLeft","Polygon",0,defaultFriction,defaultRestitution,[[[0,191.25],[10.25,191.25],[10.25,236.25],[0,245.5]],[[199.75,460],[114.75,444.2],[123.75,435.85],[199.75,451]],[[114.75,444.2],[114.75,245.5],[123.75,345.25],[123.75,435.85]],[[199.75,359],[123.75,345.25],[123.75,336.25],[199.75,350]],[[123.75,345.25],[114.75,245.5],[123.75,336.25]],[[123.75,336.25],[114.75,245.5],[123.75,245.25]],[[114.75,245.5],[0,245.5],[10.25,236.25],[123.75,236.25],[123.75,245.25]],[[199.75,259],[123.75,245.25],[123.75,236.25],[199.75,250]]]);
         CreateBody("skyRight","Polygon",0,defaultFriction,defaultRestitution,[[[76,132],[85,132],[76,286.85]],[[0,300],[76,286.85],[76,295.85],[0,309]],[[76,286.85],[85,132],[76,295.85]],[[76,295.85],[85,132],[85,394.8],[76,386.85]],[[0,400],[76,386.85],[85,394.8],[0,409]]]);
         greenBarierBody = CreateBody("greenBarier","Polygon",0,defaultFriction,defaultRestitution,[[[10,-75],[10,75],[-10,75],[-10,-75]]]);
         CreateBody("pereval","Polygon",0,defaultFriction,defaultRestitution,[[[-56,10],[-56,-10],[56,-10],[56,10]]]);
         CreateBody("pereval2","Polygon",0,defaultFriction,defaultRestitution,[[[-56,10],[-56,-10],[56,-10],[56,10]]]);
         killStar1Body = CreateBody("killStar1","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-15,0.2],[-2.15,-2.05],[-2.05,2.1]],[[-2.15,-2.05],[-0.25,-15],[2,-2.15],[2.1,2],[0.2,15],[-2.05,2.1]],[[15,-0.25],[2.1,2],[2,-2.15]]]);
         killStar2Body = CreateBody("killStar2","Polygon",defaultDensity,defaultFriction,defaultRestitution,[[[-15,0.2],[-2.15,-2.05],[-2.05,2.1]],[[-2.15,-2.05],[-0.25,-15],[2,-2.15],[2.1,2],[0.2,15],[-2.05,2.1]],[[15,-0.25],[2.1,2],[2,-2.15]]]);
         if(greenCheckLevel)
         {
            DestroyBody(greenBarierBody);
         }
         var _loc1_:b2DistanceJointDef = new b2DistanceJointDef();
         var _loc2_:b2PrismaticJointDef = new b2PrismaticJointDef();
         _loc2_.Initialize(movePlat1Body,m_ground,movePlat1Body.GetWorldCenter(),new b2Vec2(1,0));
         _loc2_.enableLimit = false;
         _loc2_.enableMotor = false;
         m_world.CreateJoint(_loc2_);
         movePlat1BodyDirection = -1;
         _loc2_.Initialize(movePlat2Body,m_ground,movePlat2Body.GetWorldCenter(),new b2Vec2(1,0));
         _loc2_.enableLimit = false;
         _loc2_.enableMotor = false;
         m_world.CreateJoint(_loc2_);
         movePlat2BodyDirection = -1;
         _loc1_.Initialize(killStar1Body,m_ground,killStar1Body.GetPosition(),new b2Vec2(killStar1Body.GetPosition().x - 100 / m_physScale,killStar1Body.GetPosition().y - 100 / m_physScale));
         m_world.CreateJoint(_loc1_);
         _loc1_.Initialize(killStar2Body,m_ground,killStar2Body.GetPosition(),new b2Vec2(killStar2Body.GetPosition().x + 100 / m_physScale,killStar2Body.GetPosition().y - 100 / m_physScale));
         m_world.CreateJoint(_loc1_);
         killStar1Body.SetAngularVelocity(10);
         killStar2Body.SetAngularVelocity(10);
         greenCheck.stop();
      }
      
      private function checkBoxSoundCompleteHandler(param1:Event) : void
      {
         checkBoxSoundChannel = null;
      }
      
      override public function Update(param1:Event) : void
      {
         super.Update(param1);
         if(playerBox.y > 500 || myContactListener.playerContactBodies.indexOf(kingStarBody1) != -1 || myContactListener.playerContactBodies.indexOf(killStar1Body) != -1 || myContactListener.playerContactBodies.indexOf(killStar2Body) != -1)
         {
            if(playerBox.IsLive())
            {
               PlayerDie();
            }
         }
         if(movePlat1.x < -1237)
         {
            movePlat1BodyDirection = 1;
         }
         if(movePlat1.x > -863)
         {
            movePlat1BodyDirection = -1;
         }
         movePlat1Body.SetLinearVelocity(new b2Vec2(3 * movePlat1BodyDirection,0));
         if(movePlat2.x < -572)
         {
            movePlat2BodyDirection = 1;
         }
         if(movePlat2.x > -68)
         {
            movePlat2BodyDirection = -1;
         }
         movePlat2Body.SetLinearVelocity(new b2Vec2(3 * movePlat2BodyDirection,0));
         if(Boolean(playerBox.hitTestObject(greenCheck)) && greenCheck.currentFrame == 1)
         {
            greenCheck.gotoAndStop(2);
            greenCheckLevel = true;
            DestroyBody(greenBarierBody);
            if(Game.soundIs && !checkBoxSoundChannel)
            {
               checkBoxSoundChannel = checkBoxSound.play(0,1);
               checkBoxSoundChannel.addEventListener(Event.SOUND_COMPLETE,checkBoxSoundCompleteHandler);
            }
         }
      }
   }
}

