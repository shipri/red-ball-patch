package Levels
{
   import Box2D.Common.Math.b2Vec2;
   import Box2D.Dynamics.Joints.b2DistanceJointDef;
   import Box2D.Dynamics.Joints.b2MouseJointDef;
   import Box2D.Dynamics.Joints.b2PrismaticJointDef;
   import Box2D.Dynamics.b2Body;
   import flash.display.MovieClip;
   import flash.events.Event;
   
   public class Level_2 extends Level
   {
      
      public var firstPlatform:MovieClip;
      
      public var checkPoint1:MovieClip;
      
      public var jump1:MovieClip;
      
      public var triangleBarier:MovieClip;
      
      public var checkPoint0:MovieClip;
      
      public var ballPlatform:MovieClip;
      
      public var platformTriangle:MovieClip;
      
      public var levelAim:MovieClip;
      
      public var kickBall:MovieClip;
      
      private var movePlatformBody:b2Body;
      
      public var movePlatform:MovieClip;
      
      public var exitPlatform:MovieClip;
      
      public var backGroundMC:MovieClip;
      
      private var movePlatformBodyDirection:int;
      
      public function Level_2()
      {
         super();
         id = 2;
         CreateBody("firstPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[166,0],[166,20],[0,20],[0,0]]]);
         CreateBody("platformTriangle","Polygon",0,defaultFriction,defaultRestitution,[[[166,0],[166,20],[0,20],[0,0]]]);
         CreateBody("triangleBarier","Polygon",0,defaultFriction,defaultRestitution,[[[68,67],[0,67],[68,15]]]);
         CreateBody("ballPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[166,0],[166,20],[0,20],[0,0]]]);
         var _loc1_:b2Body = CreateBody("kickBall","Circle",3 * defaultDensity,defaultFriction,defaultRestitution,[54]);
         CreateBody("jump1","Polygon",0,defaultFriction,defaultRestitution,[[[100,0],[100,20],[0,20],[0,0]]]);
         movePlatformBody = CreateBody("movePlatform","Polygon",defaultDensity,3 * defaultFriction,defaultRestitution,[[[40,-5],[40,5],[-40,5],[-40,-5]]]);
         CreateBody("exitPlatform","Polygon",0,defaultFriction,defaultRestitution,[[[166,0],[166,20],[0,20],[0,0]]]);
         var _loc2_:b2DistanceJointDef = new b2DistanceJointDef();
         var _loc3_:b2PrismaticJointDef = new b2PrismaticJointDef();
         var _loc4_:b2MouseJointDef = new b2MouseJointDef();
         _loc2_.Initialize(_loc1_,m_ground,new b2Vec2(148 / m_physScale,305 / m_physScale),new b2Vec2(87 / m_physScale,209 / m_physScale));
         m_world.CreateJoint(_loc2_);
         _loc3_.Initialize(movePlatformBody,m_ground,movePlatformBody.GetWorldCenter(),new b2Vec2(1,0));
         _loc3_.enableLimit = false;
         _loc3_.enableMotor = false;
         movePlatformBodyDirection = 1;
         m_world.CreateJoint(_loc3_);
      }
      
      override public function Update(param1:Event) : void
      {
         super.Update(param1);
         if(playerBox.y > 550)
         {
            if(playerBox.IsLive())
            {
               PlayerDie();
            }
         }
         if(movePlatform.x < 390)
         {
            movePlatformBodyDirection = 1;
         }
         if(movePlatform.x > 550)
         {
            movePlatformBodyDirection = -1;
         }
         movePlatformBody.SetLinearVelocity(new b2Vec2(2 * movePlatformBodyDirection,0));
      }
   }
}

