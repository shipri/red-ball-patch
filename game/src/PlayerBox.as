package
{
   import Box2D.Collision.*;
   import Box2D.Collision.Shapes.*;
   import Box2D.Common.*;
   import Box2D.Common.Math.*;
   import Box2D.Dynamics.*;
   import Box2D.Dynamics.Contacts.*;
   import Box2D.Dynamics.Joints.*;
   import Levels.Level;
   import flash.display.*;
   import flash.geom.Point;
   
   public class PlayerBox extends MovieClip
   {
      
      public var body:b2Body;
      
      private var m_worldIn:b2World;
      
      private var live:Boolean = true;
      
      private var testPoints:Array;
      
      private var m_spriteIn:Sprite;
      
      public function PlayerBox(param1:Number, param2:Number, param3:b2World, param4:Sprite)
      {
         var _loc5_:b2BodyDef = null;
         var _loc6_:b2CircleDef = null;
         testPoints = new Array();
         super();
         name = "playerBall";
         _loc5_ = new b2BodyDef();
         _loc6_ = new b2CircleDef();
         m_worldIn = param3;
         m_spriteIn = param4;
         x = param1;
         y = param2;
         param4.x = -this.x + Game.stageWidth / 2;
         param4.y = -this.y + Game.stageHeight / 2;
         _loc6_.radius = width / Level.m_physScale / 2;
         _loc6_.localPosition.Set(0,0);
         _loc6_.density = 1;
         _loc6_.friction = 0.4;
         _loc6_.restitution = 0.2;
         _loc5_.position.Set(param1 / Level.m_physScale,param2 / Level.m_physScale);
         _loc5_.userData = this;
         body = param3.CreateBody(_loc5_);
         body.SetBullet(true);
         body.CreateShape(_loc6_);
         body.SetMassFromShapes();
         param4.addChild(this);
         var _loc7_:int = 16;
         var _loc8_:Number = this.width / 2;
         var _loc9_:Number = 2 * Math.PI / _loc7_;
         var _loc10_:int = 0;
         while(_loc10_ < _loc7_)
         {
            testPoints.push(new Point(_loc8_ * Math.cos(_loc9_ * _loc10_),_loc8_ * Math.sin(_loc9_ * _loc10_)));
            _loc10_++;
         }
      }
      
      public function HitTestObjectControlPoints(param1:DisplayObject) : Boolean
      {
         var _loc3_:Point = null;
         var _loc2_:int = 0;
         while(_loc2_ < 16)
         {
            _loc3_ = this.localToGlobal(testPoints[_loc2_]);
            if(param1.hitTestPoint(_loc3_.x,_loc3_.y,true))
            {
               return true;
            }
            _loc2_++;
         }
         return false;
      }
      
      public function IsLive() : Boolean
      {
         return live;
      }
      
      public function Kill() : void
      {
         if(this.live)
         {
            m_worldIn.DestroyBody(this.body);
            m_spriteIn.removeChild(this);
            live = false;
         }
      }
   }
}

