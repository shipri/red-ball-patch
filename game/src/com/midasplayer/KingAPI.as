package com.midasplayer
{
   import flash.events.Event;
   import flash.events.EventDispatcher;
   import flash.events.IOErrorEvent;
   import flash.events.SecurityErrorEvent;
   import flash.external.ExternalInterface;
   import flash.net.SharedObject;
   import flash.net.URLLoader;
   import flash.net.URLRequest;
   import flash.net.URLVariables;
   import flash.net.navigateToURL;
   
   public class KingAPI
   {
      
      public static var gameName:String;
      
      protected static var dispatcher:EventDispatcher;
      
      private static var sessionID:String;
      
      public static var fromURL:String;
      
      public static const LINK_TYPE_RIGHT_CLICK:String = "rightclick";
      
      private static var check:String = null;
      
      public static const USER_TYPE_SUBSCRIPTION:int = 3;
      
      public static const LINK_TYPE_HIGHSCORES:String = "highscores";
      
      public static const LINK_TYPE_SIGN:String = "sign";
      
      public static var banned:Boolean = false;
      
      public static const INITIALIZED_EVENT:String = "initialized";
      
      public static var isHome:Boolean = true;
      
      public static const LINK_TYPE_OTHER_GAMES:String = "other_games";
      
      public static const USER_TYPE_REGISTERED:int = 1;
      
      private static const SAK:String = "ggfd7sday923mdsfd8csfds34";
      
      private static const loadHomeParametersURL:String = "http://www.king.com/servlet/FreeGameServlet?action=load";
      
      public static const LINK_TYPE_LOADER_MOVIE:String = "loader_movie";
      
      private static const bounceURL:String = "http://www.mygame.com/king/bounce.jsp";
      
      private static var iscore:int = 123;
      
      public static const LINK_TYPE_PROTECT:String = "protect";
      
      public static const LINK_TYPE_ADD_GAME:String = "add_game";
      
      public static const USER_TYPE_GOLD:int = 2;
      
      public static const USER_TYPE_UNREGISTERED:int = 0;
      
      public static const HOST_BANNED_EVENT:String = "hostBanned";
      
      private static const SK:String = "vf78hxcsjak77cxzhjkwad87s";
      
      private static const loadCountURL:String = "http://www.mygame.com/king/loadcount.jsp";
      
      private static var SSK:String = "ng43ui54hy35tdsnd6f54rews";
      
      public static const LINK_TYPE_LOADER_PROGRESS:String = "loader_progress";
      
      public function KingAPI()
      {
         super();
      }
      
      private static function loadUrlErrorHandler(param1:Event) : void
      {
         trace("Unable to load url: " + param1);
      }
      
      public static function resetScore() : void
      {
         iscore = 123;
         check = null;
      }
      
      public static function openOfflineProtectionLink() : void
      {
         openKingPage(LINK_TYPE_PROTECT);
      }
      
      public static function init(param1:String, param2:String) : void
      {
         var request:URLRequest;
         var so:SharedObject = null;
         var rnd1:Number = NaN;
         var rnd2:Number = NaN;
         var name:String = param1;
         var from:String = param2;
         gameName = name;
         fromURL = from;
         var loadCounter:URLLoader = new URLLoader();
         var reqvars:URLVariables = new URLVariables();
         reqvars.game = gameName;
         reqvars.from = fromURL;
         try
         {
            so = SharedObject.getLocal("sessionId");
            if(so.data.sessionID == null)
            {
               rnd1 = Number(Math.abs(Math.floor(Math.random() * -1)));
               rnd2 = Number(Math.abs(Math.floor(Math.random() * -1)));
               so.data.sessionID = rnd1.toString(16) + rnd2.toString(16);
               so.flush();
            }
            sessionID = so.data.sessionID;
         }
         catch(e:Error)
         {
            sessionID = "error";
         }
         reqvars.session = sessionID;
         request = new URLRequest(loadCountURL + "?" + reqvars.toString());
         loadCounter.addEventListener(Event.COMPLETE,loadCountHandler);
         loadCounter.addEventListener(IOErrorEvent.IO_ERROR,loadUrlErrorHandler);
         loadCounter.addEventListener(SecurityErrorEvent.SECURITY_ERROR,loadUrlErrorHandler);
         try
         {
            loadCounter.load(request);
            return;
         }
         catch(error:Error)
         {
            trace("Unable to load loadcount url: " + loadCountURL);
            trace(error.message);
            return;
         }
      }
      
      private static function loadHomeParametersHandler(param1:Event) : void
      {
         var _loc2_:URLLoader = URLLoader(param1.target);
         trace("loadCounter.data" + _loc2_.data);
      }
      
      public static function submitInternalScore() : void
      {
         checkScore();
         var _loc1_:int = (iscore - 123) / 2;
         submitScore(_loc1_);
      }
      
      public static function openOtherGamesLink() : void
      {
         openKingPage(LINK_TYPE_OTHER_GAMES);
      }
      
      public static function openKingPage(param1:String, param2:String = null) : void
      {
         var _loc3_:URLVariables = new URLVariables();
         _loc3_.game = gameName;
         _loc3_.from = fromURL;
         _loc3_.type = param1;
         _loc3_.session = sessionID;
         if(param2 != null)
         {
            _loc3_.redirect = param2;
         }
         var _loc4_:String = "_blank";
         if(isHome)
         {
            _loc4_ = "_top";
         }
         navigateToURL(new URLRequest(bounceURL + "?" + _loc3_.toString()),_loc4_);
      }
      
      private static function loadCountHandler(param1:Event) : void
      {
         var vars:URLVariables = null;
         var event:Event = param1;
         var loadCounter:URLLoader = URLLoader(event.target);
         trace("loadCounter.data :" + loadCounter.data);
         try
         {
            vars = new URLVariables(loadCounter.data);
            if(vars.h == "true")
            {
               isHome = true;
            }
            if(vars.b == "true")
            {
               banned = true;
               dispatcher.dispatchEvent(new Event(HOST_BANNED_EVENT));
            }
            else
            {
               dispatcher.dispatchEvent(new Event(INITIALIZED_EVENT));
            }
            trace("::" + vars.h + "::");
            trace("::" + vars.b + "::");
            return;
         }
         catch(e:Error)
         {
            trace("Error reading data from loadcount url: " + e);
            return;
         }
      }
      
      public static function addEventListener(param1:String, param2:Function) : void
      {
         if(dispatcher == null)
         {
            dispatcher = new EventDispatcher();
         }
         dispatcher.addEventListener(param1,param2);
      }
      
      public static function openLoaderMovieLink() : void
      {
         openKingPage(LINK_TYPE_LOADER_MOVIE);
      }
      
      public static function removeEventListener(param1:String, param2:Function) : void
      {
         if(dispatcher == null)
         {
            return;
         }
         dispatcher.removeEventListener(param1,param2);
      }
      
      public static function submitScore(param1:int) : void
      {
         var score:int = param1;
         var hash:String = md5.encrypt(score + ":" + gameName + ":" + SSK);
         try
         {
            if(isHome)
            {
               ExternalInterface.call("submitScore",score,hash);
            }
            else
            {
               openKingPage(LINK_TYPE_HIGHSCORES,"game/" + gameName + "/submit/" + score + ":" + hash);
            }
            return;
         }
         catch(e:Error)
         {
            trace(e);
            return;
         }
      }
      
      public static function submitLevel(param1:int) : void
      {
         var level:int = param1;
         var hash:String = md5.encrypt(level + ":" + gameName + ":" + SSK);
         try
         {
            if(isHome)
            {
               ExternalInterface.call("submitLevel",level,hash);
            }
            return;
         }
         catch(e:Error)
         {
            trace(e);
            return;
         }
      }
      
      public static function openHighscoresLink() : void
      {
         openKingPage(LINK_TYPE_HIGHSCORES,"game/" + gameName + "/highscores");
      }
      
      public static function openSignLink() : void
      {
         if(!isHome)
         {
            openKingPage(LINK_TYPE_SIGN);
         }
      }
      
      public static function openRightClickLink() : void
      {
         openKingPage(LINK_TYPE_RIGHT_CLICK);
      }
      
      private static function checkScore() : void
      {
         if(check != null)
         {
            if(check != md5.encrypt(iscore + ":" + gameName + ":" + SK))
            {
               SSK = "ng41ui54hy35tdsnd6f54rews";
            }
         }
      }
      
      public static function addScore(param1:int) : int
      {
         checkScore();
         var _loc2_:int = (iscore - 123) / 2;
         _loc2_ += param1;
         iscore = _loc2_ * 2 + 123;
         check = md5.encrypt(iscore + ":" + gameName + ":" + SK);
         return _loc2_;
      }
      
      public static function openLoaderProgressLink() : void
      {
         openKingPage(LINK_TYPE_LOADER_PROGRESS);
      }
      
      public static function openAddToWebsiteLink() : void
      {
         openKingPage(LINK_TYPE_ADD_GAME,"website_content.jsp");
      }
      
      public static function submitAchievement(param1:String) : void
      {
         var achievement:String = param1;
         var hash:String = md5.encrypt(achievement + ":" + gameName + ":" + SAK);
         try
         {
            if(isHome)
            {
               ExternalInterface.call("submitAchievement",achievement,hash);
            }
            return;
         }
         catch(e:Error)
         {
            trace(e);
            return;
         }
      }
   }
}

