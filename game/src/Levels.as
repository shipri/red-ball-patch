package
{
   import flash.net.SharedObject;

   /**
    * The levels kept on this computer.
    *
    * One record per level: a name, its code (the whole level, as the long
    * imp/exp text), and when it last changed.  The editor works on one of
    * them at a time and the library lists them as tabs, so a player can keep
    * a few levels about instead of the single one the editor used to hold.
    */
   public class Levels
   {
      public static const STORE_NAME:String = "RedBallLevels";

      private static var so:SharedObject;

      public static function store() : SharedObject
      {
         if(so == null)
         {
            try
            {
               so = SharedObject.getLocal(STORE_NAME,"/");
            }
            catch(e:Error)
            {
               so = null;
            }
         }
         return so;
      }

      /** Every level kept, newest change first. */
      public static function all() : Array
      {
         var out:Array = [];
         var s:SharedObject = store();
         if(s == null)
         {
            return out;
         }
         var list:Array = s.data.levels as Array;
         if(list == null)
         {
            return out;
         }
         var i:int = 0;
         while(i < list.length)
         {
            var r:Object = list[i];
            if(r != null && r.code != null)
            {
               out.push({
                  "id": String(r.id == null ? i : r.id),
                  "name": String(r.name == null ? "LEVEL " + (i + 1) : r.name),
                  "code": String(r.code),
                  "mod": Number(r.mod == null ? 0 : r.mod),
                  "pub": String(r.pub == null ? "" : r.pub),
                  "pubCode": String(r.pubCode == null ? "" : r.pubCode)
               });
            }
            i++;
         }
         out.sort(function(param1:Object, param2:Object):Number
         {
            if(param1.mod > param2.mod)
            {
               return -1;
            }
            return param1.mod < param2.mod ? 1 : 0;
         });
         return out;
      }

      /** The same list, but by name: the other sort, for fun. */
      public static function byName() : Array
      {
         var out:Array = all();
         out.sort(function(param1:Object, param2:Object):Number
         {
            var a:String = String(param1.name).toUpperCase();
            var b:String = String(param2.name).toUpperCase();
            if(a > b)
            {
               return 1;
            }
            return a < b ? -1 : 0;
         });
         return out;
      }

      public static function count() : int
      {
         return all().length;
      }

      public static function get(param1:String) : Object
      {
         var list:Array = Levels.raw();
         var i:int = 0;
         while(i < list.length)
         {
            if(String(list[i].id) == String(param1))
            {
               return list[i];
            }
            i++;
         }
         return null;
      }

      /** The record the editor is working on, or the newest one. */
      public static function current() : Object
      {
         var s:SharedObject = store();
         if(s != null && s.data.current != null)
         {
            var r:Object = Levels.get(String(s.data.current));
            if(r != null)
            {
               return r;
            }
         }
         var list:Array = all();
         return list.length > 0 ? list[0] : null;
      }

      public static function setCurrent(param1:String) : void
      {
         var s:SharedObject = store();
         if(s == null)
         {
            return;
         }
         s.data.current = String(param1);
      }

      /**
       * Save a code under a name.  The level the editor was on is overwritten;
       * a call with no id makes a new one.
       */
      public static function put(param1:String, param2:String, param3:String = null) : String
      {
         var s:SharedObject = store();
         if(s == null)
         {
            return "";
         }
         var list:Array = Levels.raw();
         var id:String = param3 == null ? Levels.makeId(list) : String(param3);
         var found:Boolean = false;
         var i:int = 0;
         while(i < list.length)
         {
            if(String(list[i].id) == id)
            {
               // the level as published is kept beside the level as it is: a
               // run on what was published goes to its board, and a run on a
               // level changed since goes nowhere but this computer
               if(String(list[i].code) != param2 && String(list[i].pubCode) != param2)
               {
                  list[i].pub = "";
                  list[i].pubCode = "";
               }
               list[i].name = param1;
               list[i].code = param2;
               list[i].mod = new Date().getTime();
               found = true;
            }
            i++;
         }
         if(!found)
         {
            list.push({
               "id": id,
               "name": param1,
               "code": param2,
               "mod": new Date().getTime()
            });
         }
         s.data.levels = list;
         s.data.current = id;
         Levels.flush(s);
         return id;
      }

      public static function remove(param1:String) : void
      {
         var s:SharedObject = store();
         if(s == null)
         {
            return;
         }
         var list:Array = Levels.raw();
         var out:Array = [];
         var i:int = 0;
         while(i < list.length)
         {
            if(String(list[i].id) != String(param1))
            {
               out.push(list[i]);
            }
            i++;
         }
         s.data.levels = out;
         if(String(s.data.current) == String(param1))
         {
            s.data.current = out.length > 0 ? String(out[0].id) : null;
         }
         Levels.flush(s);
      }

      /** Remember which number this level was published as. */
      public static function markPublished(param1:String, param2:String) : void
      {
         var s:SharedObject = store();
         if(s == null)
         {
            return;
         }
         var list:Array = Levels.raw();
         var i:int = 0;
         while(i < list.length)
         {
            if(String(list[i].id) == String(param1))
            {
               list[i].pub = String(param2);
               list[i].pubCode = String(list[i].code);
            }
            i++;
         }
         s.data.levels = list;
         Levels.flush(s);
      }

      public static function touch(param1:String, param2:String) : void
      {
         var r:Object = Levels.get(param1);
         if(r == null)
         {
            return;
         }
         Levels.put(String(r.name), param2, param1);
      }

      private static function raw() : Array
      {
         var s:SharedObject = store();
         if(s == null)
         {
            return [];
         }
         var list:Array = s.data.levels as Array;
         return list == null ? [] : list;
      }

      private static function makeId(param1:Array) : String
      {
         var n:int = param1.length + 1;
         while(true)
         {
            var id:String = "l" + n;
            var i:int = 0;
            var clash:Boolean = false;
            while(i < param1.length)
            {
               if(String(param1[i].id) == id)
               {
                  clash = true;
               }
               i++;
            }
            if(!clash)
            {
               return id;
            }
            n++;
         }
         return "l1";
      }

      private static function flush(param1:SharedObject) : void
      {
         try
         {
            param1.flush();
         }
         catch(e:Error)
         {
         }
      }

      /** "8 DEC 2026", the day a level last changed. */
      public static function whenText(param1:Number) : String
      {
         var months:Array = ["JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"];
         var d:Date = new Date(param1);
         var m:int = d.getMonth();
         return d.getDate() + " " + months[m < 0 || m > 11 ? 0 : m] + " " + d.getFullYear();
      }
   }
}
