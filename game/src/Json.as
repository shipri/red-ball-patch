package
{
   /**
    * Just enough JSON: what the leaderboard sends and what it expects back.
    *
    * A whole parser, because Flash has none and the worker answers in JSON.
    * It reads objects, arrays, strings, numbers, true/false and null, and it
    * writes the same, escaping strings properly so a name with a quote in it
    * cannot break a request.
    */
   public class Json
   {
      public static function parse(param1:String) : *
      {
         if(param1 == null)
         {
            return null;
         }
         var text:String = param1;
         var at:int = 0;
         var out:* = readValue(text,at);
         return out == null ? null : out.v;
      }

      /** An object or array, or a plain value, from here; at moves past it. */
      private static function readValue(param1:String, param2:int) : Object
      {
         var i:int = skip(param1,param2);
         if(i >= param1.length)
         {
            return null;
         }
         var c:String = param1.charAt(i);
         if(c == "{")
         {
            return readObject(param1,i);
         }
         if(c == "[")
         {
            return readArray(param1,i);
         }
         if(c == "\"")
         {
            return readString(param1,i);
         }
         return readBare(param1,i);
      }

      private static function skip(param1:String, param2:int) : int
      {
         var i:int = param2;
         while(i < param1.length)
         {
            var c:String = param1.charAt(i);
            if(c != " " && c != "\n" && c != "\r" && c != "\t" && c != ",")
            {
               break;
            }
            i++;
         }
         return i;
      }

      private static function readObject(param1:String, param2:int) : Object
      {
         var out:Object = {};
         var i:int = param2 + 1;
         while(i < param1.length)
         {
            i = skip(param1,i);
            if(i >= param1.length)
            {
               break;
            }
            if(param1.charAt(i) == "}")
            {
               i++;
               break;
            }
            var key:Object = readString(param1,i);
            if(key == null)
            {
               break;
            }
            i = skip(param1,key.at);
            if(param1.charAt(i) == ":")
            {
               i++;
            }
            var val:Object = readValue(param1,i);
            if(val == null)
            {
               break;
            }
            out[key.v] = val.v;
            i = skip(param1,val.at);
            if(param1.charAt(i) == ",")
            {
               i++;
            }
         }
         return {"v":out,"at":i};
      }

      private static function readArray(param1:String, param2:int) : Object
      {
         var out:Array = [];
         var i:int = param2 + 1;
         while(i < param1.length)
         {
            i = skip(param1,i);
            if(i >= param1.length)
            {
               break;
            }
            if(param1.charAt(i) == "]")
            {
               i++;
               break;
            }
            var val:Object = readValue(param1,i);
            if(val == null)
            {
               break;
            }
            out.push(val.v);
            i = skip(param1,val.at);
            if(param1.charAt(i) == ",")
            {
               i++;
            }
         }
         return {"v":out,"at":i};
      }

      private static function readString(param1:String, param2:int) : Object
      {
         if(param1.charAt(param2) != "\"")
         {
            return null;
         }
         var out:String = "";
         var i:int = param2 + 1;
         while(i < param1.length)
         {
            var c:String = param1.charAt(i);
            if(c == "\"")
            {
               i++;
               break;
            }
            if(c == "\\" && i + 1 < param1.length)
            {
               var e:String = param1.charAt(i + 1);
               if(e == "n")
               {
                  out += "\n";
               }
               else if(e == "t")
               {
                  out += "\t";
               }
               else if(e == "r")
               {
                  out += "\r";
               }
               else if(e == "u" && i + 5 < param1.length)
               {
                  out += String.fromCharCode(parseInt("0x" + param1.substr(i + 2,4)));
                  i += 4;
               }
               else
               {
                  out += e;
               }
               i += 2;
               continue;
            }
            out += c;
            i++;
         }
         return {"v":out,"at":i};
      }

      private static function readBare(param1:String, param2:int) : Object
      {
         var i:int = param2;
         var out:String = "";
         while(i < param1.length)
         {
            var c:String = param1.charAt(i);
            if(c == "," || c == "}" || c == "]" || c == " " || c == "\n" || c == "\r" || c == "\t")
            {
               break;
            }
            out += c;
            i++;
         }
         if(out == "true")
         {
            return {"v":true,"at":i};
         }
         if(out == "false")
         {
            return {"v":false,"at":i};
         }
         if(out == "null" || out == "")
         {
            return {"v":null,"at":i};
         }
         var n:Number = Number(out);
         return {"v":isNaN(n) ? out : n,"at":i};
      }

      public static function stringify(param1:*) : String
      {
         if(param1 == null)
         {
            return "null";
         }
         if(param1 is String)
         {
            return quote(param1 as String);
         }
         if(param1 is Number || param1 is int || param1 is uint)
         {
            return String(param1);
         }
         if(param1 is Boolean)
         {
            return param1 ? "true" : "false";
         }
         if(param1 is Array)
         {
            var parts:Array = [];
            var a:Array = param1 as Array;
            var i:int = 0;
            while(i < a.length)
            {
               parts.push(stringify(a[i]));
               i++;
            }
            return "[" + parts.join(",") + "]";
         }
         if(param1 is Object)
         {
            var bits:Array = [];
            for(var key:String in param1)
            {
               bits.push(quote(key) + ":" + stringify(param1[key]));
            }
            return "{" + bits.join(",") + "}";
         }
         return quote(String(param1));
      }

      private static function quote(param1:String) : String
      {
         var out:String = "\"";
         var i:int = 0;
         while(i < param1.length)
         {
            var c:String = param1.charAt(i);
            if(c == "\"")
            {
               out += "\\\"";
            }
            else if(c == "\\")
            {
               out += "\\\\";
            }
            else if(c == "\n")
            {
               out += "\\n";
            }
            else if(c == "\r")
            {
               out += "\\r";
            }
            else if(c == "\t")
            {
               out += "\\t";
            }
            else
            {
               out += c;
            }
            i++;
         }
         return out + "\"";
      }
   }
}
