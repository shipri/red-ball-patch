package com.midasplayer.particle
{
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.geom.ColorTransform;
   
   public class Particle
   {
      
      private var _yVel:Number;
      
      private var _xVel:Number;
      
      private var _stageWidth:Number;
      
      private var _stageHeight:Number;
      
      private var _alphaDecr:Number = 0;
      
      private var clip:DisplayObject;
      
      public function Particle(param1:Class, param2:DisplayObjectContainer, param3:Number, param4:Number, param5:Number, param6:Number)
      {
         super();
         _stageWidth = param5;
         _stageHeight = param6;
         clip = new param1();
         param2.addChild(clip);
         clip.x = param3;
         clip.y = param4;
      }
      
      public function update() : *
      {
         clip.x += _xVel;
         clip.y += _yVel;
         clip.alpha -= _alphaDecr;
      }
      
      public function setSize(param1:Number) : *
      {
         clip.width = param1;
         clip.height = param1;
      }
      
      public function setColour(param1:Number) : *
      {
         var _loc2_:ColorTransform = new ColorTransform();
         _loc2_.color = param1;
         clip.transform.colorTransform = _loc2_;
      }
      
      public function setAlphaDecr(param1:Number) : void
      {
         _alphaDecr = param1;
      }
      
      public function destroy() : void
      {
         clip.parent.removeChild(clip);
         clip = null;
      }
      
      public function setVel(param1:Number, param2:Number) : *
      {
         _xVel = param1;
         _yVel = param2;
      }
   }
}

