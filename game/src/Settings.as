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

      public static function toggleTheme() : String
      {
         setTheme(theme() == DARK ? LIGHT : DARK);
         return theme();
      }
   }
}
