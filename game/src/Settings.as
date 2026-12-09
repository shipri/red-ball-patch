package
{
   import flash.net.SharedObject;

   /**
    * The few things the player sets that are not a level or a run.
    *
    * Kept in a `SharedObject` of their own -- the name lives in `Profile`
    * because runs are filed under it, the theme is only how things look -- so
    * a copy of the game has one look from one launch to the next.
    */
   public class Settings
   {
      public static const LIGHT:String = "light";
      public static const DARK:String = "dark";

      public static const ACCURATE:String = "accurate";
      public static const BALANCED:String = "balanced";
      public static const FAST:String = "fast";

      private static var store:SharedObject;

      private static function so() : SharedObject
      {
         if(store == null)
         {
            store = SharedObject.getLocal("RedBallSettings");
         }
         return store;
      }

      /** Which look the game is drawn in: light paper, or ink-dark boards. */
      public static function theme() : String
      {
         return String(so().data.theme) == DARK ? DARK : LIGHT;
      }

      public static function setTheme(param1:String) : void
      {
         so().data.theme = param1 == DARK ? DARK : LIGHT;
         so().flush(100);
      }

      /**
       * How many turns the solver takes over each step of the world.
       *
       * Box2D settles every contact by iterating, and a map with a lot of
       * blocks in it has a lot of contacts: ten passes over all of them every
       * frame is what makes a heavy level crawl on a slow machine.  Fewer
       * passes is looser -- a tall stack can give a little under its own
       * weight -- but the step itself is the same length, so nothing moves
       * faster or slower, only less surely.  ACCURATE is the engine as the
       * game shipped; the other two are there for a machine that cannot keep
       * up.
       */
      public static function physics() : String
      {
         var name:String = String(so().data.physics);
         if(name == BALANCED || name == FAST)
         {
            return name;
         }
         return ACCURATE;
      }

      public static function setPhysics(param1:String) : void
      {
         so().data.physics = param1 == BALANCED || param1 == FAST ? param1 : ACCURATE;
         so().flush(100);
      }

      /** The number of solver iterations that setting asks the world for. */
      public static function iterations() : int
      {
         var name:String = physics();
         if(name == FAST)
         {
            return 4;
         }
         if(name == BALANCED)
         {
            return 6;
         }
         return 10;
      }

      public static function cyclePhysics() : String
      {
         var name:String = physics();
         setPhysics(name == ACCURATE ? BALANCED : name == BALANCED ? FAST : ACCURATE);
         return physics();
      }

      public static function toggleTheme() : String
      {
         setTheme(theme() == DARK ? LIGHT : DARK);
         return theme();
      }
   }
}
