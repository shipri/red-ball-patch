package com.midasplayer.particle
{
   import flash.display.Sprite;
   import flash.events.Event;
   
   public class Main extends Sprite
   {
      
      private var maxSize:Number = 29;
      
      private var numParticles:int = 20;
      
      private var maxXVel:Number = 1;
      
      private var minYVel:Number = -1;
      
      private var maxAlpha:Number = 0.02;
      
      private var maxYVel:Number = 1;
      
      private var particles:Array = new Array();
      
      private var minXVel:Number = -1;
      
      private var minSize:Number = 12;
      
      private var minAlpha:Number = 0.01;
      
      private var emitter:*;
      
      public function Main()
      {
         super();
         addEventListener(Event.ENTER_FRAME,enterFrame);
      }
      
      public function setEmitterClip(param1:*) : void
      {
         emitter = param1;
      }
      
      public function kill() : void
      {
         removeEventListener(Event.ENTER_FRAME,enterFrame);
         var _loc1_:Number = 0;
         while(_loc1_ < particles.length)
         {
            particles[_loc1_].destroy();
            _loc1_++;
         }
      }
      
      private function randRange(param1:Number, param2:Number) : Number
      {
         return Math.random() * (param2 - param1) + param1;
      }
      
      private function createNewParticle() : void
      {
         var _loc1_:* = new Particle(spark,emitter,-10,-7,stage.stageWidth,stage.stageHeight);
         _loc1_.setVel(randRange(minXVel,maxXVel),randRange(minYVel,maxYVel));
         _loc1_.setSize(randRange(minSize,maxSize));
         particles.push(_loc1_);
         while(particles.length > numParticles)
         {
            _loc1_ = particles.shift();
            _loc1_.destroy();
         }
         var _loc2_:Number = 0;
         while(_loc2_ < particles.length)
         {
            particles[_loc2_].update();
            _loc2_++;
         }
      }
      
      private function enterFrame(param1:Event) : *
      {
         createNewParticle();
      }
   }
}

