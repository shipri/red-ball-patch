package
{
   import flash.net.SharedObject;

   /**
    * The levels this player has opened, newest first.
    *
    * A level is remembered by what it is: its code (the whole level, so it can
    * be rebuilt and played again), the name it was given, and the number it was
    * published as, when it has one.  The key a level is remembered *by* is its
    * code, because a code is what a level is; the number is only how people
    * talk about it.
    */
   public class PlayedLevels
   {
      private static const SO_NAME:String = "RedBallPlayed";
      private static const MAX:int = 24;

      private static var so:SharedObject;
      private static var loaded:Boolean = false;
      private static var entries:Array = [];

      /** Levels played, most recent first: { code, name, id }. */
      public static function list() : Array
      {
         load();
         var out:Array = [];
         var i:int = 0;
         while(i < entries.length)
         {
            out.push(copy(entries[i]));
            i++;
         }
         return out;
      }

      public static function count() : int
      {
         return list().length;
      }

      /** Note that a level is being played: it goes to the front, once. */
      public static function note(param1:String, param2:String = "", param3:String = "") : void
      {
         if(param1 == null || param1.length < 6)
         {
            // a code is a level; anything shorter is an ID that lost its code
            return;
         }
         load();
         var code:String = param1.toLowerCase();
         var kept:Array = [{
            "code": param1,
            "name": param2 == null ? "" : param2,
            "id": param3 == null ? "" : param3
         }];
         var i:int = 0;
         while(i < entries.length && kept.length < MAX)
         {
            var e:Object = entries[i];
            if(String(e.code).toLowerCase() != code)
            {
               // a name or a number learned later is kept with the level
               if(String(e.code).toLowerCase() == code)
               {
                  kept[0].name = e.name;
               }
               kept.push(copy(e));
            }
            i++;
         }
         if(kept.length > 0 && (kept[0].name == null || kept[0].name == "") && kept.length > 1)
         {
            kept[0].name = kept[1].name;
         }
         entries = kept;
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
         var code:String = param1.toLowerCase();
         var kept:Array = [];
         var i:int = 0;
         while(i < entries.length)
         {
            if(String(entries[i].code).toLowerCase() != code)
            {
               kept.push(entries[i]);
            }
            i++;
         }
         entries = kept;
         save();
      }

      /** What to call a level: its name, its number, or the start of its code. */
      public static function labelOf(param1:Object) : String
      {
         if(param1 == null)
         {
            return "LEVEL";
         }
         var name:String = param1.name == null ? "" : String(param1.name);
         if(name.length > 0)
         {
            return name.toUpperCase();
         }
         return String(param1.code).toUpperCase().substr(0,10);
      }

      private static function copy(param1:Object) : Object
      {
         return {
            "code": String(param1.code == null ? "" : param1.code),
            "name": String(param1.name == null ? "" : param1.name),
            "id": String(param1.id == null ? "" : param1.id)
         };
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
         }
         if(so == null)
         {
            return;
         }
         var raw:Array = so.data.list as Array;
         if(raw == null)
         {
            return;
         }
         var i:int = 0;
         while(i < raw.length)
         {
            var it:* = raw[i];
            if(it is String)
            {
               // what an older build kept: codes and nothing else
               if(String(it).length >= 6)
               {
                  entries.push({"code":String(it),"name":"","id":""});
               }
            }
            else if(it != null && it.code != null)
            {
               entries.push(copy(it));
            }
            i++;
         }
      }

      private static function save() : void
      {
         if(so == null)
         {
            return;
         }
         so.data.list = entries;
         try
         {
            so.flush();
         }
         catch(e:Error)
         {
         }
      }
   }
}
