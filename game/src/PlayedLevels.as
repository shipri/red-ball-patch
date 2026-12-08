package
{
   import flash.net.SharedObject;

   /**
    * The level codes this player has opened, newest first.
    *
    * A level is its code, so remembering that a level was played is one string:
    * the list can rebuild any of them, play it, or open its board, without
    * keeping a copy of the level.
    */
   public class PlayedLevels
   {
      private static const SO_NAME:String = "RedBallPlayed";
      private static const MAX:int = 24;

      private static var so:SharedObject;
      private static var loaded:Boolean = false;
      private static var codes:Array = [];

      /** Level codes, most recently played first. */
      public static function list() : Array
      {
         load();
         return codes;
      }

      public static function count() : int
      {
         return list().length;
      }

      /** Note that a level is being played: it goes to the front, once. */
      public static function note(param1:String) : void
      {
         if(param1 == null || param1.length == 0)
         {
            return;
         }
         load();
         var code:String = param1.toLowerCase();
         var kept:Array = [];
         kept.push(param1);
         var i:int = 0;
         while(i < codes.length && kept.length < MAX)
         {
            if(String(codes[i]).toLowerCase() != code)
            {
               kept.push(codes[i]);
            }
            i++;
         }
         codes = kept;
         save();
      }

      /** Take a level off the list.  The level itself is its code; nothing else goes. */
      public static function forget(param1:String) : void
      {
         if(param1 == null)
         {
            return;
         }
         load();
         var kept:Array = [];
         var i:int = 0;
         while(i < codes.length)
         {
            if(String(codes[i]) != param1)
            {
               kept.push(codes[i]);
            }
            i++;
         }
         codes = kept;
         save();
      }

      private static function save() : void
      {
         if(so == null)
         {
            return;
         }
         try
         {
            so.data.codes = codes;
            so.flush();
         }
         catch(e:Error)
         {
         }
      }

      private static function load() : void
      {
         if(loaded)
         {
            return;
         }
         loaded = true;
         try
         {
            so = SharedObject.getLocal(SO_NAME,"/");
         }
         catch(e:Error)
         {
            so = null;
            return;
         }
         var saved:* = so.data.codes;
         if(!(saved is Array))
         {
            return;
         }
         var kept:Array = [];
         var i:int = 0;
         while(i < saved.length && kept.length < MAX)
         {
            var code:* = saved[i];
            i++;
            if(code is String && String(code).length > 0)
            {
               kept.push(String(code));
            }
         }
         codes = kept;
      }
   }
}
