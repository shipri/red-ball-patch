package
{
   import flash.display.DisplayObject;
   import flash.display.MovieClip;
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.IOErrorEvent;
   import flash.events.KeyboardEvent;
   import flash.events.MouseEvent;
   import flash.geom.Rectangle;
   import flash.display.Stage;
   import flash.media.SoundMixer;
   import flash.media.SoundTransform;
   import flash.net.FileFilter;
   import flash.net.FileReference;
   import flash.system.System;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.text.TextFormat;
   import flash.ui.Keyboard;
   import flash.utils.ByteArray;

   /**
    * The level editor: a palette of the game's own blocks down the left, the
    * level being built on the right, and the whole screen to itself.
    *
    * The palette is every distinct clip the seventeen levels place, filtered by
    * what the block does, with the block's own art for a picture and one line
    * saying what it is.  Entry 0 is where the ball starts, 1 the exit.
    *
    * Place with a click, drag to line it up, R turns it, D copies it, Del
    * throws it away, right-drag or the arrows move the view, +/- zoom.  The
    * level is saved after every change, and comes out as a text code -- which
    * is what a .rb1l file holds -- so it can be pasted anywhere and brought
    * back.
    */
   public class EditorScreen extends Sprite
   {
      private static const W:int = 550;
      private static const H:int = 400;
      private static const BAR:int = 22;
      private static const PAL_W:int = 130;
      private static const STATUS_Y:int = 352;
      private static const ROW_H:int = 22;
      private static const ROWS:int = 11;
      private static const PAL_TOP:int = 74;
      private static const GRID:int = 10;
      private static const STEP:Number = 15;

      private static const TOOL_PLACE:int = 0;
      private static const TOOL_PAN:int = 1;

      private static const CAT_ALL:int = 0;
      private static const CAT_PLAT:int = 1;
      private static const CAT_MOVE:int = 2;
      private static const CAT_HAZ:int = 3;
      private static const CAT_BAR:int = 4;
      private static const CAT_MISC:int = 5;

      private static const CAT_NAMES:Array = ["ALL","PLATFORM","MOVING","DANGER","BARRIER","OTHER"];
      private static const CAT_SHORT:Array = ["ALL","PLAT","MOVE","HAZ","BAR","ETC"];
      private static const CAT_COLOURS:Array = [0xE0E6EC,0x7FC4FF,0xFFC24A,0xFF6B6B,0xB58CFF,0x8FA3B0];
      private static const CAT_HINTS:Array = [
         "everything the game has",
         "stands still, the ball rests on it",
         "travels on its own",
         "touching it kills the ball",
         "a wall -- it stops the ball",
         "balls, jumpers and scenery"
      ];

      private var preloader:Preloader;

      private var board:Sprite;
      private var grid:Shape;
      private var hover:Shape;
      private var dropLine:Shape;
      private var maskShape:Shape;
      private var palette:Sprite;
      private var rowsLayer:Sprite;
      private var chipLayer:Sprite;
      private var chrome:Shape;
      private var markerStart:Sprite;
      private var markerGoal:Sprite;
      private var statusLeft:PixLabel;
      private var statusRight:PixLabel;
      private var pageLabel:PixLabel;
      private var toolLabel:PixLabel;
      private var toolButton:Sprite;
      private var snapButton:Sprite;
      private var searchBox:TextField;
      private var search:String = "";
      private var redoStack:Array = [];
      private var snap:Boolean = true;
      private var lastWheel:Number = 0;
      private var stageRef:Stage = null;
      private var modal:Sprite;
      private var modalCode:TextField;
      private var modalIsInput:Boolean = false;
      private var modalNote:PixLabel;

      private var entries:Array;
      private var view:Array;
      private var category:int = CAT_ALL;
      private var page:int = 0;
      private var sel:int = 0;
      private var open:Boolean = false;

      private var partIndex:int = -1;
      private var partLayer:Sprite;
      private var partHint:PixLabel;
      private var partChips:Object = {};
      private var selShape:Shape;
      private var placedClips:Array = [];
      private var rowClips:Array = [];
      private var sizes:Object = {};
      private var undoStack:Array = [];

      private var camX:Number = 0;
      private var camY:Number = 0;
      private var zoom:Number = 1;
      private var canvasX:Number = PAL_W + 2;
      private var canvasY:Number = BAR;
      private var canvasW:Number = W - PAL_W - 2;
      private var canvasH:Number = STATUS_Y - BAR;

      private var dragIndex:int = -1;
      private var dragDX:Number = 0;
      private var dragDY:Number = 0;
      private var panning:Boolean = false;
      private var panMX:Number = 0;
      private var panMY:Number = 0;
      private var panCX:Number = 0;
      private var panCY:Number = 0;
      private var hovered:MovieClip = null;
      private var keys:Object = {};
      private var tool:int = TOOL_PLACE;
      private var pending:int = -1;
      private var fileRef:FileReference;

      public function EditorScreen(param1:Preloader)
      {
         super();
         this.preloader = param1;
         EditorState.load();
         this.buildEntries();
         this.drawChrome();
         this.buildBoard();
         this.buildPalette();
         this.rebuildView();
         this.rebuild();
         this.updateCamera();
         this.updateStatus();
         addEventListener(Event.ADDED_TO_STAGE,this.onAdded);
         addEventListener(Event.REMOVED_FROM_STAGE,this.onRemoved);
      }

      // ---- the catalogue ----------------------------------------------------

      private function buildEntries() : void
      {
         this.entries = [{"special":"start","cat":CAT_ALL},{"special":"goal","cat":CAT_ALL}];
         var seen:Object = {};
         var i:int = 0;
         while(i < EditorBlocks.ALL.length)
         {
            var b:Object = EditorBlocks.ALL[i];
            var key:String = b.l + ":" + b.n;
            if(seen[key] == null)
            {
               seen[key] = true;
               this.entries.push({"block":i,"cat":this.categoryOf(String(b.n))});
            }
            i++;
         }
      }

      /** What a block does, guessed from what its level calls it. */
      private function categoryOf(param1:String) : int
      {
         var n:String = param1.toLowerCase();
         if(n.indexOf("kill") >= 0 || n.indexOf("axe") >= 0 || n.indexOf("danger") >= 0 || n.indexOf("boom") >= 0 || n.indexOf("voronka") >= 0 || n == "star")
         {
            return CAT_HAZ;
         }
         if(n.indexOf("barier") >= 0 || n.indexOf("wall") >= 0 || n.indexOf("gate") >= 0)
         {
            return CAT_BAR;
         }
         if(n.indexOf("move") >= 0 || n.indexOf("crank") >= 0 || n.indexOf("koleso") >= 0 || n.indexOf("koleco") >= 0 || n.indexOf("vagon") >= 0 || n.indexOf("train") >= 0 || n.indexOf("car") >= 0 || n.indexOf("skate") >= 0 || n.indexOf("spin") >= 0 || n.indexOf("roll") >= 0 || n.indexOf("drop") >= 0)
         {
            return CAT_MOVE;
         }
         if(n.indexOf("plat") >= 0 || n.indexOf("floor") >= 0 || n.indexOf("ceil") >= 0 || n.indexOf("potolok") >= 0 || n.indexOf("rampa") >= 0 || n.indexOf("step") >= 0 || n.indexOf("bridge") >= 0 || n.indexOf("cube") >= 0 || n.indexOf("box") >= 0 || n.indexOf("triangle") >= 0 || n.indexOf("luk") >= 0 || n.indexOf("pereval") >= 0 || n.indexOf("pol") >= 0 || n.indexOf("plato") >= 0)
         {
            return CAT_PLAT;
         }
         return CAT_MISC;
      }

      // ---- chrome -----------------------------------------------------------

      private function drawChrome() : void
      {
         this.chrome = new Shape();
         this.chrome.graphics.beginFill(0x0A0E12);
         this.chrome.graphics.drawRect(0,0,W,H);
         this.chrome.graphics.endFill();
         this.chrome.graphics.beginFill(0x121A21);
         this.chrome.graphics.drawRect(0,0,W,BAR);
         this.chrome.graphics.beginFill(0x0E141A);
         this.chrome.graphics.drawRect(0,BAR,PAL_W,H - BAR);
         this.chrome.graphics.endFill();
         this.chrome.graphics.beginFill(0x0E141A);
         this.chrome.graphics.drawRect(0,STATUS_Y,W,H - STATUS_Y);
         this.chrome.graphics.endFill();
         addChild(this.chrome);

         var line:Shape = new Shape();
         line.graphics.beginFill(0x22303C);
         line.graphics.drawRect(0,BAR - 1,W,1);
         line.graphics.drawRect(0,STATUS_Y,W,1);
         line.graphics.drawRect(PAL_W,BAR,1,STATUS_Y - BAR);
         addChild(line);

         var title:PixLabel = new PixLabel("LEVEL EDITOR",1,0xF2F6F8);
         title.x = 6;
         title.y = 8;
         addChild(title);

         this.addButton("zoomout",104,3,16,16,"-",0x1E2A33);
         this.addButton("fit",122,3,24,16,"FIT",0x1E2A33);
         this.addButton("zoomin",148,3,16,16,"+",0x1E2A33);
         this.toolButton = this.addButton("tool",168,3,38,16,"PLACE",0x1E2A33);
         this.addButton("pal",208,3,28,16,"PAL",0x1E2A33);
         this.snapButton = this.addButton("snap",238,3,34,16,"SNAP",0x1E2A33);
         this.addButton("undo",274,3,32,16,"UNDO",0x1E2A33);
         this.addButton("redo",308,3,32,16,"REDO",0x1E2A33);
         this.addButton("play",342,3,36,16,"PLAY",0x1B6B36);
         this.addButton("save",380,3,36,16,"SAVE",0x1E2A33);
         this.addButton("load",418,3,36,16,"LOAD",0x1E2A33);
         this.addButton("clear",456,3,30,16,"CLR",0x5A2A2A);
         this.addButton("exit",488,3,38,16,"EXIT",0x1E2A33);

         this.statusLeft = new PixLabel("",1,0xE0E6EC);
         this.statusLeft.x = 6;
         this.statusLeft.y = STATUS_Y + 5;
         this.statusLeft.name = "statusL";
         addChild(this.statusLeft);

         this.statusRight = new PixLabel("",1,0x7F8F9C,PixLabel.RIGHT);
         this.statusRight.x = W - 6;
         this.statusRight.y = STATUS_Y + 5;
         this.statusRight.name = "statusR";
         addChild(this.statusRight);

         this.buildPartPanel();
      }

      /**
       * The strip along the bottom: what the block under the cursor does, and
       * the knobs for the block that is selected.  A part's settings are its
       * own -- the same spike can kill in one place and be scenery elsewhere --
       * so they live here rather than in the palette.
       */
      private function buildPartPanel() : void
      {
         this.partHint = new PixLabel("CLICK A PLACED BLOCK TO SET IT UP",1,0x5E7484);
         this.partHint.x = 6;
         this.partHint.y = STATUS_Y + 24;
         this.partHint.name = "partHint";
         addChild(this.partHint);

         this.partLayer = new Sprite();
         this.partLayer.name = "partLayer";
         addChild(this.partLayer);

         var chips:Array = [["kill",38],["anchor",46],["side",38],["up",28],["speed",40],["close",16]];
         var x:Number = 6;
         var i:int = 0;
         while(i < chips.length)
         {
            var b:Sprite = this.button("p:" + chips[i][0],x,STATUS_Y + 22,Number(chips[i][1]),18,"",0x1E2A33);
            this.partLayer.addChild(b);
            this.partChips[String(chips[i][0])] = b;
            x += Number(chips[i][1]) + 4;
            i++;
         }
         this.partLayer.visible = false;
      }

      private function setChip(param1:String, param2:String, param3:uint) : void
      {
         var s:Sprite = this.partChips[param1] as Sprite;
         if(s == null)
         {
            return;
         }
         var l:PixLabel = s.getChildByName("label") as PixLabel;
         if(l != null)
         {
            l.text = param2;
         }
         var g:Shape = s.getChildAt(0) as Shape;
         if(g != null)
         {
            g.graphics.clear();
            g.graphics.beginFill(param3);
            g.graphics.drawRect(0,0,s.width,18);
            g.graphics.endFill();
            g.graphics.beginFill(0xFFFFFF,0.06);
            g.graphics.drawRect(0,0,s.width,1);
            g.graphics.endFill();
         }
      }

      /** The block that is selected, or -1. */
      private function partOf() : Object
      {
         if(this.partIndex < 0 || this.partIndex >= EditorState.layout.length)
         {
            return null;
         }
         return EditorState.layout[this.partIndex];
      }

      private function selectPart(param1:int) : void
      {
         this.partIndex = param1;
         this.showPart();
      }

      private function showPart() : void
      {
         this.drawSelection();
         var it:Object = this.partOf();
         if(this.partHint != null)
         {
            this.partHint.visible = it == null;
         }
         if(this.partLayer != null)
         {
            this.partLayer.visible = it != null;
         }
         if(it == null)
         {
            this.updateStatus();
            return;
         }
         var def:Object = EditorBlocks.ALL[int(it.k)];
         var s:Object = PartSettings.of(it,def);
         this.setChip("kill",int(s.k) != 0 ? "KILL" : "SAFE",int(s.k) != 0 ? 0x8C2B2B : 0x1E2A33);
         this.setChip("anchor",int(s.a) != 0 ? "SOLID" : "LOOSE",int(s.a) != 0 ? 0x1E2A33 : 0x255B7A);
         this.setChip("side","SIDE",int(s.m) == PartSettings.MOVE_X ? 0x1B5B7A : 0x1E2A33);
         this.setChip("up","UP",int(s.m) == PartSettings.MOVE_Y ? 0x1B5B7A : 0x1E2A33);
         this.setChip("speed",int(s.v) == 0 ? "SLOW" : int(s.v) == 2 ? "FAST" : "NORM",int(s.m) == PartSettings.MOVE_NONE ? 0x141B21 : 0x1E2A33);
         this.setChip("close","X",0x33202A);
         var line:String = "PART " + String(def.n).toUpperCase() + " -- " + PartSettings.describe(s);
         this.updateStatus(line);
         if(PixelText.measure(line,1) > 300)
         {
            this.statusLeft.text = PixelText.fit(line,300,1);
            this.statusRight.text = "";
         }
      }

      private function drawSelection() : void
      {
         if(this.selShape == null)
         {
            return;
         }
         this.selShape.graphics.clear();
         if(this.partIndex < 0 || this.partIndex >= this.placedClips.length)
         {
            return;
         }
         var c:MovieClip = this.placedClips[this.partIndex].clip as MovieClip;
         if(c == null || c.parent == null)
         {
            return;
         }
         var b:Rectangle = c.getBounds(this);
         this.selShape.graphics.lineStyle(2,0x9BE86A,0.95);
         this.selShape.graphics.drawRect(b.x - 1,b.y - 1,b.width + 2,b.height + 2);
      }

      /** One knob: whatever it says now, pressed, it says the other thing. */
      private function togglePart(param1:String) : void
      {
         var it:Object = this.partOf();
         if(it == null)
         {
            return;
         }
         this.pushUndo();
         var s:Object = PartSettings.of(it,EditorBlocks.ALL[int(it.k)]);
         if(param1 == "kill")
         {
            s.k = int(s.k) != 0 ? 0 : 1;
         }
         else if(param1 == "anchor")
         {
            s.a = int(s.a) != 0 ? 0 : 1;
         }
         else if(param1 == "side")
         {
            s.m = int(s.m) == PartSettings.MOVE_X ? PartSettings.MOVE_NONE : PartSettings.MOVE_X;
         }
         else if(param1 == "up")
         {
            s.m = int(s.m) == PartSettings.MOVE_Y ? PartSettings.MOVE_NONE : PartSettings.MOVE_Y;
         }
         else if(param1 == "speed")
         {
            s.v = (int(s.v) + 1) % 3;
         }
         it.s = {"k":int(s.k),"a":int(s.a),"m":int(s.m),"v":int(s.v)};
         EditorState.save();
         this.showPart();
         this.updateStatus("PART " + String(EditorBlocks.ALL[int(it.k)].n).toUpperCase() + "  " + PartSettings.describe(it.s));
      }

      private function buildBoard() : void
      {
         this.board = new Sprite();
         this.board.name = "board";
         this.board.x = this.canvasX;
         this.board.y = this.canvasY;
         addChild(this.board);

         this.maskShape = new Shape();
         addChild(this.maskShape);
         this.board.mask = this.maskShape;

         this.grid = new Shape();
         this.board.addChild(this.grid);

         this.markerStart = this.marker(0x4FC3F7,"S");
         this.markerStart.name = "markStart";
         this.board.addChild(this.markerStart);
         this.markerGoal = this.marker(0x9BE86A,"G");
         this.markerGoal.name = "markGoal";
         this.board.addChild(this.markerGoal);

         this.dropLine = new Shape();
         this.board.addChild(this.dropLine);

         this.hover = new Shape();
         addChild(this.hover);

         this.selShape = new Shape();
         this.selShape.name = "selShape";
         addChild(this.selShape);

         this.board.mouseEnabled = false;
         this.board.mouseChildren = false;

         addEventListener(MouseEvent.MOUSE_DOWN,this.onScreenDown);
         addEventListener(MouseEvent.MOUSE_WHEEL,this.onWheel);

         this.maskShape.graphics.clear();
         this.maskShape.graphics.beginFill(0x000000);
         this.maskShape.graphics.drawRect(this.canvasX + 1,this.canvasY,this.canvasW - 1,this.canvasH);
         this.maskShape.graphics.endFill();
      }

      private function buildPalette() : void
      {
         this.palette = new Sprite();
         this.palette.name = "palette";
         addChild(this.palette);

         this.chipLayer = new Sprite();
         this.palette.addChild(this.chipLayer);
         var i:int = 0;
         while(i < 6)
         {
            var chip:Sprite = this.button("c:" + i,4 + (i % 3) * 42,24 + int(i / 3) * 16,40,14,String(CAT_SHORT[i]),0x16212A);
            this.chipLayer.addChild(chip);
            var dot:Shape = new Shape();
            dot.graphics.beginFill(uint(CAT_COLOURS[i]));
            dot.graphics.drawRect(0,0,3,3);
            chip.addChild(dot);
            dot.x = 3;
            dot.y = 5;
            i++;
         }
         this.positionChips();

         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 10;
         fmt.color = 0xDDE6EC;
         this.searchBox = new TextField();
         this.searchBox.defaultTextFormat = fmt;
         this.searchBox.background = true;
         this.searchBox.backgroundColor = 0x05080B;
         this.searchBox.border = true;
         this.searchBox.borderColor = 0x2E4453;
         this.searchBox.x = 4;
         this.searchBox.y = 57;
         this.searchBox.width = PAL_W - 8;
         this.searchBox.height = 16;
         this.searchBox.type = TextFieldType.INPUT;
         this.searchBox.text = "";
         this.searchBox.name = "search";
         this.searchBox.addEventListener(Event.CHANGE,this.onSearch);
         this.palette.addChild(this.searchBox);

         this.rowsLayer = new Sprite();
         this.palette.addChild(this.rowsLayer);

         this.addButton("prev",4,320,20,18,"<",0x16212A);
         this.addButton("next",PAL_W - 24,320,20,18,">",0x16212A);
         this.pageLabel = new PixLabel("",1,0x7F8F9C,PixLabel.CENTER);
         this.pageLabel.x = PAL_W / 2;
         this.pageLabel.y = 326;
         this.palette.addChild(this.pageLabel);
      }

      private function positionChips() : void
      {
         var i:int = 0;
         while(i < 6)
         {
            var chip:Sprite = this.chipLayer.getChildAt(i) as Sprite;
            if(chip != null)
            {
               chip.alpha = this.category == i ? 1 : 0.55;
            }
            i++;
         }
      }

      // ---- buttons ----------------------------------------------------------

      private function addButton(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : Sprite
      {
         var s:Sprite = this.button(param1,param2,param3,param4,param5,param6,param7);
         addChild(s);
         return s;
      }

      private function button(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         g.graphics.beginFill(param7);
         g.graphics.drawRect(0,0,param4,param5);
         g.graphics.endFill();
         g.graphics.beginFill(0xFFFFFF,0.06);
         g.graphics.drawRect(0,0,param4,1);
         g.graphics.endFill();
         s.addChild(g);
         var l:PixLabel = new PixLabel(param6,1,0xE8EEF2,PixLabel.CENTER);
         l.x = Math.round(param4 / 2);
         l.y = Math.round((param5 - 7) / 2);
         l.name = "label";
         s.addChild(l);
         s.x = param2;
         s.y = param3;
         s.name = param1;
         s.buttonMode = true;
         s.mouseChildren = false;
         s.addEventListener(MouseEvent.CLICK,this.onButton);
         return s;
      }

      private function onButton(param1:MouseEvent) : void
      {
         var s:DisplayObject = param1.currentTarget as DisplayObject;
         if(s == null)
         {
            return;
         }
         var id:String = s.name;
         if(id.indexOf("p:") == 0)
         {
            var what:String = id.substr(2);
            if(what == "close")
            {
               this.selectPart(-1);
            }
            else
            {
               this.togglePart(what);
            }
            return;
         }
         if(id.indexOf("c:") == 0)
         {
            this.category = int(id.substr(2));
            this.positionChips();
            this.rebuildView();
            return;
         }
         if(id == "zoomout")
         {
            this.setZoom(this.zoom / 1.5);
         }
         else if(id == "zoomin")
         {
            this.setZoom(this.zoom * 1.5);
         }
         else if(id == "fit")
         {
            this.fit();
         }
         else if(id == "tool")
         {
            this.tool = this.tool == TOOL_PLACE ? TOOL_PAN : TOOL_PLACE;
            this.setToolLabel();
         }
         else if(id == "pal")
         {
            this.setPaletteOpen(this.palette.visible);
         }
         else if(id == "play")
         {
            this.play();
         }
         else if(id == "save")
         {
            this.showExport();
         }
         else if(id == "load")
         {
            this.showImport();
         }
         else if(id == "clear")
         {
            this.pushUndo();
            this.partIndex = -1;
            EditorState.clear();
            this.rebuild();
            this.updateCamera();
            this.fit();
            this.updateStatus("level cleared");
         }
         else if(id == "exit")
         {
            this.exit();
         }
         else if(id == "snap")
         {
            this.snap = !this.snap;
            var l:PixLabel = this.snapButton.getChildByName("label") as PixLabel;
            if(l != null)
            {
               l.text = this.snap ? "SNAP" : "FREE";
               l.colourOf(this.snap ? 0xE8EEF2 : 0xFFC24A);
            }
         }
         else if(id == "undo")
         {
            this.undo();
         }
         else if(id == "redo")
         {
            this.redo();
         }
         else if(id == "prev")
         {
            this.page--;
            this.showPage();
         }
         else if(id == "next")
         {
            this.page++;
            this.showPage();
         }
         else if(id == "m:copy")
         {
            this.copyCode();
         }
         else if(id == "m:file")
         {
            this.saveFile();
         }
         else if(id == "m:open")
         {
            this.openFile();
         }
         else if(id == "m:load")
         {
            this.applyCode(this.modalCode == null ? "" : this.modalCode.text);
         }
         else if(id == "m:done" || id == "m:cancel")
         {
            this.closeModal();
         }
      }

      private function setToolLabel() : void
      {
         var l:PixLabel = this.toolButton.getChildByName("label") as PixLabel;
         if(l != null)
         {
            l.text = this.tool == TOOL_PAN ? "PAN" : "PLACE";
         }
      }

      // ---- the palette ------------------------------------------------------

      private function onSearch(param1:Event) : void
      {
         this.search = this.searchBox == null ? "" : this.searchBox.text.toLowerCase();
         this.rebuildView();
      }

      private function matches(param1:Object) : Boolean
      {
         if(this.search == "")
         {
            return true;
         }
         var name:String = param1.special == null ? String(EditorBlocks.ALL[int(param1.block)].n) : (param1.special == "start" ? "ball start" : "exit goal");
         return name.toLowerCase().indexOf(this.search) >= 0;
      }

      private function rebuildView() : void
      {
         this.view = [];
         var i:int = 0;
         while(i < this.entries.length)
         {
            var e:Object = this.entries[i];
            if((this.category == CAT_ALL || e.special != null || int(e.cat) == this.category) && this.matches(e))
            {
               this.view.push(e);
            }
            i++;
         }
         this.page = 0;
         this.showPage();
      }

      private function showPage() : void
      {
         var pages:int = Math.max(1,Math.ceil(this.view.length / ROWS));
         if(this.page >= pages)
         {
            this.page = pages - 1;
         }
         if(this.page < 0)
         {
            this.page = 0;
         }
         this.clearRowClips();
         while(this.rowsLayer.numChildren > 0)
         {
            this.rowsLayer.removeChildAt(0);
         }
         var i:int = 0;
         while(i < ROWS)
         {
            var idx:int = this.page * ROWS + i;
            if(idx >= this.view.length)
            {
               break;
            }
            this.rowsLayer.addChild(this.paletteRow(idx,PAL_TOP + i * ROW_H));
            i++;
         }
         this.pageLabel.text = (this.page + 1) + "/" + pages;
         this.updateSelectionBox();
      }

      /** The art in the rows goes back to the pool the rows are thrown away. */
      private function clearRowClips() : void
      {
         var i:int = 0;
         while(i < this.rowClips.length)
         {
            var rec:Object = this.rowClips[i];
            var c:MovieClip = rec.clip as MovieClip;
            if(c != null && c.parent != null)
            {
               c.parent.removeChild(c);
               ArtFactory.put(int(rec.l),String(rec.n),c);
            }
            i++;
         }
         this.rowClips = [];
      }

      private function paletteRow(param1:int, param2:Number) : Sprite
      {
         var row:Sprite = new Sprite();
         var e:Object = this.view[param1];
         var bg:Shape = new Shape();
         bg.graphics.beginFill(param1 % 2 == 0 ? 0x121A21 : 0x0E151B);
         bg.graphics.drawRect(2,param2,PAL_W - 4,ROW_H);
         bg.graphics.endFill();
         row.addChild(bg);

         var cat:int = e.special != null ? CAT_ALL : int(e.cat);
         var dot:Shape = new Shape();
         dot.graphics.beginFill(uint(CAT_COLOURS[cat]));
         dot.graphics.drawRect(0,0,3,ROW_H - 4);
         dot.x = 2;
         dot.y = param2 + 2;
         row.addChild(dot);

         var art:Sprite = new Sprite();
         art.name = "preview";
         art.x = 8;
         art.y = param2 + 2;
         row.addChild(art);
         if(e.special != null)
         {
            var m:Sprite = this.marker(e.special == "start" ? 0x4FC3F7 : 0x9BE86A,e.special == "start" ? "S" : "G");
            m.x = 12;
            m.y = 9;
            art.addChild(m);
         }
         else
         {
            var clip:MovieClip = ArtFactory.take(int(EditorBlocks.ALL[int(e.block)].l),String(EditorBlocks.ALL[int(e.block)].n));
            if(clip != null)
            {
               var b:Rectangle = clip.getBounds(clip);
               var w:Number = Math.max(1,b.width);
               var h:Number = Math.max(1,b.height);
               var s:Number = Math.min(30 / w,18 / h);
               clip.scaleX = s;
               clip.scaleY = s;
               clip.x = 15 - (b.x + w / 2) * s;
               clip.y = 9 - (b.y + h / 2) * s;
               art.addChild(clip);
               this.rowClips.push({"clip":clip,"l":int(EditorBlocks.ALL[int(e.block)].l),"n":String(EditorBlocks.ALL[int(e.block)].n)});
            }
         }

         var name:String = e.special != null ? (e.special == "start" ? "BALL START" : "EXIT") : String(EditorBlocks.ALL[int(e.block)].n);
         var l:PixLabel = new PixLabel(PixelText.fit(name,80,1),1,0xE8EEF2);
         l.x = 42;
         l.y = param2 + 8;
         row.addChild(l);

         row.name = String(param1);
         row.mouseChildren = false;
         row.addEventListener(MouseEvent.CLICK,this.onRowClick);
         if(param1 == this.selectedRow())
         {
            var box:Shape = new Shape();
            box.graphics.beginFill(0x1E88E5,0.18);
            box.graphics.drawRect(2,param2,PAL_W - 4,ROW_H);
            box.graphics.endFill();
            box.graphics.beginFill(0x4FC3F7);
            box.graphics.drawRect(2,param2,2,ROW_H);
            box.graphics.endFill();
            row.addChildAt(box,0);
         }
         return row;
      }

      private function selectedRow() : int
      {
         var i:int = this.page * ROWS;
         while(i < this.page * ROWS + ROWS)
         {
            if(i == this.sel)
            {
               return i;
            }
            i++;
         }
         return -1;
      }

      private function onRowClick(param1:MouseEvent) : void
      {
         var row:DisplayObject = param1.currentTarget as DisplayObject;
         if(row == null)
         {
            return;
         }
         this.pending = int(row.name);
      }

      private function updateSelectionBox() : void
      {
         this.updateStatus();
      }

      private function applyPending() : void
      {
         if(this.pending < 0)
         {
            return;
         }
         var idx:int = this.pending;
         this.pending = -1;
         if(idx == this.sel)
         {
            return;
         }
         this.sel = idx;
         this.showPage();
      }

      // ---- the level on the board ------------------------------------------

      private function rebuild() : void
      {
         var i:int = 0;
         while(i < this.placedClips.length)
         {
            var rec:Object = this.placedClips[i];
            var c:MovieClip = rec.clip as MovieClip;
            if(c != null)
            {
               if(c.parent == this.board)
               {
                  this.board.removeChild(c);
               }
               ArtFactory.put(int(rec.l),String(rec.n),c);
            }
            i++;
         }
         this.placedClips = [];
         i = 0;
         while(i < EditorState.layout.length)
         {
            var it:Object = EditorState.layout[i];
            var def:Object = EditorBlocks.ALL[int(it.k)];
            var clip:MovieClip = ArtFactory.take(int(def.l),String(def.n));
            if(clip != null)
            {
               clip.x = Number(it.x);
               clip.y = Number(it.y);
               clip.rotation = Number(it.rot);
               this.board.addChild(clip);
            }
            this.placedClips.push({"clip":clip,"l":int(def.l),"n":String(def.n)});
            i++;
         }
         if(this.partIndex >= EditorState.layout.length)
         {
            this.partIndex = -1;
         }
         this.showPart();
      }

      private function indexOfClip(param1:DisplayObject) : int
      {
         if(param1 == null)
         {
            return -1;
         }
         var i:int = 0;
         while(i < this.placedClips.length)
         {
            if(this.placedClips[i].clip === param1)
            {
               return i;
            }
            i++;
         }
         return -1;
      }

      private function clipUnder(param1:Number, param2:Number) : MovieClip
      {
         var i:int = this.placedClips.length - 1;
         while(i >= 0)
         {
            var c:MovieClip = this.placedClips[i].clip as MovieClip;
            if(c != null && c.parent == this.board)
            {
               try
               {
                  if(c.hitTestPoint(param1,param2,true))
                  {
                     return c;
                  }
               }
               catch(e:Error)
               {
               }
            }
            i--;
         }
         return null;
      }

      // ---- camera -----------------------------------------------------------

      private function toWorldX(param1:Number) : Number
      {
         return (param1 - this.canvasX) / this.zoom + this.camX;
      }

      private function toWorldY(param1:Number) : Number
      {
         return (param1 - this.canvasY) / this.zoom + this.camY;
      }

      private function snapX(param1:Number) : Number
      {
         var v:Number = this.toWorldX(param1);
         return this.snap ? Math.round(v / GRID) * GRID : Math.round(v);
      }

      private function snapY(param1:Number) : Number
      {
         var v:Number = this.toWorldY(param1);
         return this.snap ? Math.round(v / GRID) * GRID : Math.round(v);
      }

      /**
       * A world point in the "quantised" form the text code carries: tens of
       * pixels, and rounded here so the code and the level agree.
       */
      private function quant(param1:Number) : Number
      {
         return Math.round(param1 / 10) * 10;
      }

      private function setZoom(param1:Number) : void
      {
         this.zoomAt(param1,this.canvasX + this.canvasW / 2,this.canvasY + this.canvasH / 2);
      }

      /** Zoom, keeping the level point under (sx,sy) where it is on screen. */
      private function zoomAt(param1:Number, param2:Number, param3:Number) : void
      {
         var z:Number = Math.max(0.3,Math.min(3,param1));
         if(z == this.zoom)
         {
            return;
         }
         var wx:Number = this.toWorldX(param2);
         var wy:Number = this.toWorldY(param3);
         this.zoom = z;
         this.camX = wx - (param2 - this.canvasX) / z;
         this.camY = wy - (param3 - this.canvasY) / z;
         this.updateCamera();
      }

      /** A placed block's box, in the level's own coordinates. */
      private function rectOf(param1:int) : Rectangle
      {
         if(param1 < 0 || param1 >= this.placedClips.length)
         {
            return null;
         }
         var c:MovieClip = this.placedClips[param1].clip as MovieClip;
         if(c == null)
         {
            return null;
         }
         try
         {
            return c.getBounds(this.board);
         }
         catch(e:Error)
         {
            return null;
         }
      }

      /** The first thing the ball would land on below (x,y), or null over a void. */
      private function groundUnder(param1:Number, param2:Number) : Rectangle
      {
         var best:Rectangle = null;
         var i:int = 0;
         while(i < this.placedClips.length)
         {
            var r:Rectangle = this.rectOf(i);
            if(r != null && r.width > 1 && param1 >= r.left - 14 && param1 <= r.right + 14 && r.top >= param2 - 8)
            {
               if(best == null || r.top < best.top)
               {
                  best = r;
               }
            }
            i++;
         }
         return best;
      }

      /** The block (x,y) is inside, if any -- the ball would start stuck. */
      private function insideBlock(param1:Number, param2:Number) : Rectangle
      {
         var i:int = 0;
         while(i < this.placedClips.length)
         {
            var r:Rectangle = this.rectOf(i);
            if(r != null && r.width > 1 && param1 > r.left - 8 && param1 < r.right + 8 && param2 > r.top + 2 && param2 < r.bottom - 2)
            {
               return r;
            }
            i++;
         }
         return null;
      }

      /**
       * Put the ball somewhere it can actually play: out of any block it is
       * standing in, and above something solid.  Over a void it is moved over
       * the block nearest the middle of the view, which is the part of the
       * level being looked at.
       */
      private function fixStart() : void
      {
         if(EditorState.layout.length == 0)
         {
            return;
         }
         var moved:Boolean = false;
         var stuck:Rectangle = this.insideBlock(EditorState.startX,EditorState.startY);
         if(stuck != null)
         {
            EditorState.startY = Math.round((stuck.top - 34) / 10) * 10;
            moved = true;
         }
         if(this.groundUnder(EditorState.startX,EditorState.startY) == null)
         {
            var cx:Number = this.camX + this.canvasW / 2 / this.zoom;
            var cy:Number = this.camY + this.canvasH / 2 / this.zoom;
            var best:Rectangle = null;
            var bestD:Number = 1e9;
            var i:int = 0;
            while(i < this.placedClips.length)
            {
               var r:Rectangle = this.rectOf(i);
               if(r != null && r.width > 4)
               {
                  var dx:Number = r.left + r.width / 2 - cx;
                  var dy:Number = r.top + r.height / 2 - cy;
                  var d:Number = dx * dx + dy * dy;
                  if(d < bestD)
                  {
                     bestD = d;
                     best = r;
                  }
               }
               i++;
            }
            if(best != null)
            {
               EditorState.startX = Math.round((best.left + best.width / 2) / 10) * 10;
               EditorState.startY = Math.round((best.top - 50) / 10) * 10;
               moved = true;
            }
         }
         if(moved)
         {
            EditorState.startSet = true;
            EditorState.save();
            this.updateCamera();
         }
      }

      /** A dashed line from the ball's start down to what it lands on. */
      private function updateDrop() : void
      {
         if(this.dropLine == null)
         {
            return;
         }
         this.dropLine.graphics.clear();
         var ground:Rectangle = this.groundUnder(EditorState.startX,EditorState.startY);
         var colour:uint = ground == null ? 0xFF6B6B : 0x4FC3F7;
         var bottom:Number = ground == null ? EditorState.startY + 500 : ground.top;
         var w:Number = 1 / this.zoom;
         this.dropLine.graphics.beginFill(colour,ground == null ? 0.5 : 0.35);
         var y:Number = EditorState.startY + 11;
         while(y < bottom)
         {
            this.dropLine.graphics.drawRect(EditorState.startX - w / 2,y,w,6 / this.zoom);
            y += 14 / this.zoom;
         }
         this.dropLine.graphics.endFill();
      }

      private function updateCamera() : void
      {
         if(this.board == null)
         {
            return;
         }
         this.board.scaleX = this.zoom;
         this.board.scaleY = this.zoom;
         this.board.x = this.canvasX - this.camX * this.zoom;
         this.board.y = this.canvasY - this.camY * this.zoom;
         this.drawGrid();
         this.markerStart.scaleX = this.markerStart.scaleY = 1 / this.zoom;
         this.markerGoal.scaleX = this.markerGoal.scaleY = 1 / this.zoom;
         this.markerStart.x = EditorState.startX;
         this.markerStart.y = EditorState.startY;
         this.markerGoal.x = EditorState.goalX;
         this.markerGoal.y = EditorState.goalY;
         this.updateDrop();
         this.drawSelection();
      }

      private function drawGrid() : void
      {
         if(this.grid == null)
         {
            return;
         }
         this.grid.graphics.clear();
         var worldW:Number = this.canvasW / this.zoom;
         var worldH:Number = this.canvasH / this.zoom;
         var minor:Number = 1 / this.zoom;
         this.grid.graphics.lineStyle(minor,0x1B2A35,1);
         var x:Number = Math.floor(this.camX / 50) * 50;
         while(x < this.camX + worldW)
         {
            this.grid.graphics.moveTo(x,this.camY);
            this.grid.graphics.lineTo(x,this.camY + worldH);
            x += 50;
         }
         var y:Number = Math.floor(this.camY / 50) * 50;
         while(y < this.camY + worldH)
         {
            this.grid.graphics.moveTo(this.camX,y);
            this.grid.graphics.lineTo(this.camX + worldW,y);
            y += 50;
         }
         this.grid.graphics.lineStyle(minor,0x2E4453,1);
         var x2:Number = Math.floor(this.camX / 250) * 250;
         while(x2 < this.camX + worldW)
         {
            this.grid.graphics.moveTo(x2,this.camY);
            this.grid.graphics.lineTo(x2,this.camY + worldH);
            x2 += 250;
         }
         var y2:Number = Math.floor(this.camY / 250) * 250;
         while(y2 < this.camY + worldH)
         {
            this.grid.graphics.moveTo(this.camX,y2);
            this.grid.graphics.lineTo(this.camX + worldW,y2);
            y2 += 250;
         }
      }

      /** Frame everything built, or give up and show the origin. */
      private function fit() : void
      {
         if(EditorState.layout.length == 0)
         {
            this.zoom = 1;
            this.camX = -40;
            this.camY = 0;
            this.updateCamera();
            return;
         }
         var minX:Number = Number(EditorState.layout[0].x);
         var maxX:Number = minX;
         var minY:Number = Number(EditorState.layout[0].y);
         var maxY:Number = minY;
         var i:int = 1;
         while(i < EditorState.layout.length)
         {
            var it:Object = EditorState.layout[i];
            minX = Math.min(minX,Number(it.x));
            maxX = Math.max(maxX,Number(it.x));
            minY = Math.min(minY,Number(it.y));
            maxY = Math.max(maxY,Number(it.y));
            i++;
         }
         minX = Math.min(minX,EditorState.startX) - 80;
         maxX = Math.max(maxX,EditorState.goalX) + 80;
         minY = Math.min(minY,EditorState.startY) - 80;
         maxY = Math.max(maxY,EditorState.goalY) + 80;
         var z:Number = Math.min(this.canvasW / (maxX - minX),this.canvasH / (maxY - minY),1.2);
         this.zoom = Math.max(0.3,Math.min(2.5,z));
         this.camX = (minX + maxX) / 2 - this.canvasW / 2 / this.zoom;
         this.camY = (minY + maxY) / 2 - this.canvasH / 2 / this.zoom;
         this.updateCamera();
      }

      // ---- mouse and keys ---------------------------------------------------

      private function onScreenDown(param1:MouseEvent) : void
      {
         if(this.modal != null)
         {
            return;
         }
         // A click on the level takes the keyboard back from the search box.
         try
         {
            if(stage != null && stage.focus is TextField)
            {
               stage.focus = null;
            }
         }
         catch(e:Error)
         {
         }
         if(this.mouseX < this.canvasX || this.mouseX > this.canvasX + this.canvasW)
         {
            return;
         }
         if(this.mouseY < this.canvasY || this.mouseY > this.canvasY + this.canvasH)
         {
            return;
         }
         var button:int = this.buttonOf(param1);
         if(this.tool == TOOL_PAN || button == 2)
         {
            this.panning = true;
            this.panMX = this.mouseX;
            this.panMY = this.mouseY;
            this.panCX = this.camX;
            this.panCY = this.camY;
            return;
         }
         var under:MovieClip = this.clipUnder(this.mouseX,this.mouseY);
         var idx:int = this.indexOfClip(under);
         if(idx >= 0)
         {
            this.selectPart(idx);
            this.pushUndo();
            this.dragIndex = idx;
            this.dragDX = Number(EditorState.layout[idx].x) - this.toWorldX(this.mouseX);
            this.dragDY = Number(EditorState.layout[idx].y) - this.toWorldY(this.mouseY);
            return;
         }
         var e:Object = this.view[this.sel];
         if(e == null)
         {
            return;
         }
         if(e.special != null)
         {
            this.pushUndo();
            if(e.special == "start")
            {
               EditorState.startX = this.snapX(this.mouseX);
               EditorState.startY = this.snapY(this.mouseY);
               EditorState.startSet = true;
               this.updateCamera();
               EditorState.save();
               this.updateStatus("ball starts here");
            }
            else
            {
               EditorState.goalX = this.snapX(this.mouseX);
               EditorState.goalY = this.snapY(this.mouseY);
               this.updateCamera();
               EditorState.save();
               this.updateStatus("exit is here");
            }
            return;
         }
         this.pushUndo();
         this.partIndex = -1;
         var item:Object = {"k":int(e.block),"x":this.snapX(this.mouseX),"y":this.snapY(this.mouseY),"rot":0};
         EditorState.layout.push(item);
         this.rebuild();
         this.dragIndex = EditorState.layout.length - 1;
         this.dragDX = 0;
         this.dragDY = 0;
         EditorState.save();
         this.updateStatus();
      }

      private function onStageMove(param1:MouseEvent) : void
      {
         if(this.modal != null)
         {
            return;
         }
         if(this.panning)
         {
            this.camX = this.panCX - (this.mouseX - this.panMX) / this.zoom;
            this.camY = this.panCY - (this.mouseY - this.panMY) / this.zoom;
            this.updateCamera();
            return;
         }
         if(this.dragIndex >= 0 && this.dragIndex < EditorState.layout.length)
         {
            var it:Object = EditorState.layout[this.dragIndex];
            it.x = this.snapX(this.mouseX) + this.dragDX;
            it.y = this.snapY(this.mouseY) + this.dragDY;
            var c:MovieClip = this.placedClips.length > this.dragIndex ? this.placedClips[this.dragIndex].clip as MovieClip : null;
            if(c != null)
            {
               c.x = Number(it.x);
               c.y = Number(it.y);
            }
            this.drawSelection();
            return;
         }
         if(this.mouseX < this.canvasX || this.mouseX > this.canvasX + this.canvasW || this.mouseY < this.canvasY || this.mouseY > this.canvasY + this.canvasH)
         {
            this.hover.graphics.clear();
            this.hovered = null;
            return;
         }
         this.hovered = this.clipUnder(this.mouseX,this.mouseY);
         this.hover.graphics.clear();
         if(this.hovered != null)
         {
            var b:Rectangle = this.hovered.getBounds(this);
            this.hover.graphics.lineStyle(1,0x4FC3F7,0.9);
            this.hover.graphics.drawRect(b.x - 0.5,b.y - 0.5,b.width + 1,b.height + 1);
         }
      }

      private function onStageUp(param1:MouseEvent) : void
      {
         if(this.panning)
         {
            this.panning = false;
            return;
         }
         if(this.dragIndex >= 0)
         {
            this.dragIndex = -1;
            EditorState.save();
            this.updateStatus();
         }
      }

      private function onWheel(param1:MouseEvent) : void
      {
         var d:Number = 0;
         try
         {
            d = param1.delta;
         }
         catch(e:Error)
         {
            return;
         }
         if(d == 0)
         {
            return;
         }
         var now:Number = new Date().time;
         if(now - this.lastWheel < 40)
         {
            return;
         }
         this.lastWheel = now;
         this.zoomAt(d > 0 ? this.zoom / 1.25 : this.zoom * 1.25,this.mouseX,this.mouseY);
      }

      /** Whether a text field has the keyboard, as the search box and the code box do. */
      private function typing() : Boolean
      {
         try
         {
            return stage != null && stage.focus is TextField;
         }
         catch(e:Error)
         {
            return false;
         }
      }

      private function onKeyDown(param1:KeyboardEvent) : void
      {
         if(this.modal == null && this.typing())
         {
            return;
         }
         if(this.modal != null)
         {
            if(param1.keyCode == Keyboard.ESCAPE)
            {
               this.closeModal();
            }
            return;
         }
         var code:int = param1.keyCode;
         switch(code)
         {
            case Keyboard.LEFT:
            case 65:
            case Keyboard.RIGHT:
            case 68:
            case Keyboard.UP:
            case 87:
            case Keyboard.DOWN:
            case 83:
               this.keys[code] = true;
               return;
            case 82:
               this.rotateHovered(param1.shiftKey ? 90 : STEP);
               break;
            case Keyboard.DELETE:
            case Keyboard.BACKSPACE:
               this.deleteHovered();
               this.swallow(param1);
               break;
            case 67:
               this.duplicateHovered();
               break;
            case 90:
               this.undo();
               break;
            case 70:
               this.fit();
               break;
            case 187:
            case 107:
               this.setZoom(this.zoom * 1.25);
               break;
            case 189:
            case 109:
               this.setZoom(this.zoom / 1.25);
               break;
            case 32:
               this.tool = this.tool == TOOL_PLACE ? TOOL_PAN : TOOL_PLACE;
               this.setToolLabel();
               this.swallow(param1);
               break;
            default:
               return;
         }
      }

      private function onKeyUp(param1:KeyboardEvent) : void
      {
         delete this.keys[param1.keyCode];
      }

      private function onFrame(param1:Event) : void
      {
         this.applyPending();
         var speed:Number = 8 / this.zoom;
         var moved:Boolean = false;
         if(this.keys[Keyboard.LEFT] || this.keys[65])
         {
            this.camX -= speed;
            moved = true;
         }
         if(this.keys[Keyboard.RIGHT] || this.keys[68])
         {
            this.camX += speed;
            moved = true;
         }
         if(this.keys[Keyboard.UP] || this.keys[87])
         {
            this.camY -= speed;
            moved = true;
         }
         if(this.keys[Keyboard.DOWN] || this.keys[83])
         {
            this.camY += speed;
            moved = true;
         }
         if(moved)
         {
            this.updateCamera();
         }
      }

      // ---- editing ----------------------------------------------------------

      private function pushUndo() : void
      {
         this.undoStack.push(EditorState.cloneLayout());
         if(this.undoStack.length > 40)
         {
            this.undoStack.shift();
         }
      }

      private function undo() : void
      {
         if(this.undoStack.length == 0)
         {
            this.updateStatus("nothing to undo");
            return;
         }
         this.redoStack.push(EditorState.cloneLayout());
         EditorState.layout = this.undoStack.pop() as Array;
         this.rebuild();
         EditorState.save();
         this.updateStatus("undone");
      }

      private function redo() : void
      {
         if(this.redoStack.length == 0)
         {
            this.updateStatus("nothing to redo");
            return;
         }
         this.undoStack.push(EditorState.cloneLayout());
         EditorState.layout = this.redoStack.pop() as Array;
         this.rebuild();
         EditorState.save();
         this.updateStatus("redone");
      }

      private function rotateHovered(param1:Number) : void
      {
         var idx:int = this.indexOfClip(this.hovered);
         if(idx < 0)
         {
            this.updateStatus("point at a block, then R");
            return;
         }
         this.pushUndo();
         var it:Object = EditorState.layout[idx];
         it.rot = (Number(it.rot) + param1) % 360;
         var c:MovieClip = this.placedClips[idx].clip as MovieClip;
         if(c != null)
         {
            c.rotation = Number(it.rot);
         }
         EditorState.save();
         this.updateStatus("turned to " + int(it.rot) + " degrees");
      }

      private function deleteHovered() : void
      {
         var idx:int = this.indexOfClip(this.hovered);
         if(idx < 0)
         {
            if(EditorState.layout.length > 0)
            {
               idx = EditorState.layout.length - 1;
            }
            else
            {
               return;
            }
         }
         this.pushUndo();
         EditorState.layout.splice(idx,1);
         this.hovered = null;
         this.hover.graphics.clear();
         this.rebuild();
         EditorState.save();
         this.updateStatus();
      }

      private function duplicateHovered() : void
      {
         var idx:int = this.indexOfClip(this.hovered);
         if(idx < 0)
         {
            this.updateStatus("point at a block, then C");
            return;
         }
         this.pushUndo();
         var it:Object = EditorState.layout[idx];
         var copy:Object = {"k":int(it.k),"x":Number(it.x) + 40,"y":Number(it.y) - 40,"rot":Number(it.rot)};
         EditorState.layout.push(copy);
         this.rebuild();
         EditorState.save();
         this.updateStatus("copied");
      }

      // ---- save and load ----------------------------------------------------

      private function showExport() : void
      {
         EditorState.save();
         var code:String = EditorState.toCode();
         var copied:Boolean = false;
         try
         {
            System.setClipboard(code);
            copied = true;
         }
         catch(e:Error)
         {
            copied = false;
         }
         this.openModal("LEVEL CODE",copied ? "copied to the clipboard -- it is in the box too" : "select the box and copy it",code,false);
      }

      private function showImport() : void
      {
         this.openModal("PASTE A LEVEL CODE","click the box, paste the code, then LOAD",EditorState.toCode(),true);
      }

      private function openModal(param1:String, param2:String, param3:String, param4:Boolean) : void
      {
         this.closeModal();
         this.modalIsInput = param4;
         this.modal = new Sprite();
         var shade:Shape = new Shape();
         shade.graphics.beginFill(0x000000,0.8);
         shade.graphics.drawRect(0,0,W,H);
         shade.graphics.endFill();
         this.modal.addChild(shade);

         var panel:Shape = new Shape();
         panel.graphics.beginFill(0x121A21);
         panel.graphics.drawRect(24,80,W - 48,240);
         panel.graphics.endFill();
         panel.graphics.beginFill(0x2E4453);
         panel.graphics.drawRect(24,80,W - 48,2);
         panel.graphics.endFill();
         this.modal.addChild(panel);

         var title:PixLabel = new PixLabel(param1,1,0xF2F6F8);
         title.x = 34;
         title.y = 92;
         this.modal.addChild(title);

         var hint:PixLabel = new PixLabel(param2,1,0x7F8F9C);
         hint.x = 34;
         hint.y = 104;
         this.modal.addChild(hint);

         var fmt:TextFormat = new TextFormat();
         fmt.font = "Consolas";
         fmt.size = 10;
         fmt.color = 0xFFFFFF;
         var tf:TextField = new TextField();
         tf.defaultTextFormat = fmt;
         tf.background = true;
         tf.backgroundColor = 0x05080B;
         tf.border = true;
         tf.borderColor = 0x2E4453;
         tf.multiline = true;
         tf.wordWrap = true;
         tf.x = 34;
         tf.y = 120;
         tf.width = W - 68;
         tf.height = 110;
         tf.selectable = true;
         if(param4)
         {
            tf.type = TextFieldType.INPUT;
            tf.text = "";
         }
         else
         {
            tf.text = param3;
         }
         this.modal.addChild(tf);
         this.modalCode = tf;

         this.modalNote = new PixLabel("",1,0xFFC24A);
         this.modalNote.x = 34;
         this.modalNote.y = 236;
         this.modal.addChild(this.modalNote);

         if(param4)
         {
            this.addModalButton("m:load",34,272,60,18,"LOAD",0x1B6B36);
            this.addModalButton("m:open",100,272,60,18,"FILE",0x1E2A33);
            this.addModalButton("m:cancel",W - 94,272,60,18,"CANCEL",0x1E2A33);
         }
         else
         {
            this.addModalButton("m:copy",34,272,60,18,"COPY",0x1E2A33);
            this.addModalButton("m:file",100,272,60,18,"FILE",0x1E2A33);
            this.addModalButton("m:done",W - 94,272,60,18,"DONE",0x1B6B36);
         }

         addChild(this.modal);
         try
         {
            if(param4)
            {
               stage.focus = tf;
            }
         }
         catch(e:Error)
         {
         }
         this.setChildIndex(this.modal,this.numChildren - 1);
      }

      private function addModalButton(param1:String, param2:Number, param3:Number, param4:Number, param5:Number, param6:String, param7:uint) : void
      {
         var s:Sprite = this.button(param1,param2,param3,param4,param5,param6,param7);
         this.modal.addChild(s);
      }

      private function closeModal() : void
      {
         if(this.modal == null)
         {
            return;
         }
         try
         {
            if(stage != null && stage.focus == this.modalCode)
            {
               stage.focus = null;
            }
         }
         catch(e:Error)
         {
         }
         if(this.modal.parent == this)
         {
            removeChild(this.modal);
         }
         this.modal = null;
         this.modalCode = null;
      }

      private function copyCode() : void
      {
         if(this.modalCode == null)
         {
            return;
         }
         try
         {
            System.setClipboard(this.modalCode.text);
            this.modalNote.text = "copied";
         }
         catch(e:Error)
         {
            this.modalNote.text = "no clipboard here -- select and copy";
         }
      }

      private function saveFile() : void
      {
         var code:String = this.modalCode == null ? EditorState.toCode() : this.modalCode.text;
         try
         {
            var fr:FileReference = new FileReference();
            fr.save(code,"level.rb1l");
            if(this.modalNote != null)
            {
               this.modalNote.text = "saving level.rb1l";
            }
         }
         catch(e:Error)
         {
            if(this.modalNote != null)
            {
               this.modalNote.text = "no file dialogs here -- use the code";
            }
         }
      }

      private function openFile() : void
      {
         try
         {
            var fr:FileReference = new FileReference();
            fr.addEventListener(Event.SELECT,this.onFileSelected);
            fr.addEventListener(Event.COMPLETE,this.onFileLoaded);
            fr.addEventListener(IOErrorEvent.IO_ERROR,this.onFileError);
            this.fileRef = fr;
            fr.browse([new FileFilter("Red Ball level","*.rb1l")]);
         }
         catch(e:Error)
         {
            if(this.modalNote != null)
            {
               this.modalNote.text = "no file dialogs here -- paste the code";
            }
         }
      }

      private function onFileSelected(param1:Event) : void
      {
         try
         {
            this.fileRef.load();
         }
         catch(e:Error)
         {
            if(this.modalNote != null)
            {
               this.modalNote.text = "could not open that file";
            }
         }
      }

      private function onFileLoaded(param1:Event) : void
      {
         try
         {
            var ba:ByteArray = this.fileRef.data as ByteArray;
            this.applyCode(ba.readUTFBytes(ba.length));
         }
         catch(e:Error)
         {
            if(this.modalNote != null)
            {
               this.modalNote.text = "could not read that file";
            }
         }
      }

      private function onFileError(param1:Event) : void
      {
         if(this.modalNote != null)
         {
            this.modalNote.text = "could not read that file";
         }
      }

      private function applyCode(param1:String) : void
      {
         var err:String = EditorState.fromCode(param1);
         if(err != null)
         {
            if(this.modalNote != null)
            {
               this.modalNote.text = err;
            }
            else
            {
               this.updateStatus(err);
            }
            return;
         }
         this.pushUndo();
         this.rebuild();
         EditorState.save();
         this.closeModal();
         this.fit();
         this.updateStatus("loaded " + EditorState.layout.length + " blocks");
      }

      // ---- status -----------------------------------------------------------

      private function updateStatus(param1:String = null) : void
      {
         if(this.statusLeft == null)
         {
            return;
         }
         if(param1 != null)
         {
            this.statusLeft.text = PixelText.fit(param1,260,1);
         }
         else if(EditorState.layout.length > 0 && this.groundUnder(EditorState.startX,EditorState.startY) == null)
         {
            this.statusLeft.text = PixelText.fit("NO GROUND UNDER THE BALL -- PLAY drops it over a block",260,1);
         }
         else
         {
            this.statusLeft.text = PixelText.fit(this.describe(),260,1);
         }
         var right:String = EditorState.layout.length + " BLOCKS    SNAP " + (this.snap ? "ON" : "OFF") + "    R TURN   C COPY   DEL ERASE";
         var room:Number = W - 12 - PixelText.measure(this.statusLeft.text,1) - 12;
         if(PixelText.measure(right,1) > room)
         {
            right = EditorState.layout.length + " BLOCKS";
         }
         this.statusRight.text = right;
      }

      private function describe() : String
      {
         var e:Object = this.view == null || this.sel >= this.view.length ? null : this.view[this.sel];
         if(e == null)
         {
            return "PLACE -- click the level";
         }
         if(e.special != null)
         {
            if(e.special == "start")
            {
               if(EditorState.layout.length > 0 && this.groundUnder(EditorState.startX,EditorState.startY) == null)
               {
                  return "BALL START -- nothing under it: the ball would fall; put it above a platform";
               }
               return "BALL START -- click the level to put the ball there";
            }
            return "EXIT -- click the level to put the goal there";
         }
         var b:Object = EditorBlocks.ALL[int(e.block)];
         return "PLACE " + String(b.n) + "   " + String(CAT_NAMES[int(e.cat)]) + "   " + this.sizeOf(int(e.block)) + "   " + String(CAT_HINTS[int(e.cat)]);
      }

      /** "200x20, stands still" -- measured from the block's own art. */
      private function sizeOf(param1:int) : String
      {
         var b:Object = EditorBlocks.ALL[param1];
         var key:String = b.l + ":" + b.n;
         if(this.sizes[key] != null)
         {
            return String(this.sizes[key]);
         }
         var clip:MovieClip = ArtFactory.take(int(b.l),String(b.n));
         var out:String = "";
         if(clip != null)
         {
            try
            {
               var r:Rectangle = clip.getBounds(clip);
               out = Math.round(r.width) + "x" + Math.round(r.height) + " " + String(b.t);
            }
            catch(e:Error)
            {
               out = String(b.t);
            }
            ArtFactory.put(int(b.l),String(b.n),clip);
         }
         this.sizes[key] = out;
         return out;
      }

      // ---- opening and closing ---------------------------------------------

      private function onAdded(param1:Event) : void
      {
         this.open = true;
         addEventListener(Event.ENTER_FRAME,this.onFrame);
         this.stageRef = stage;
         this.mute(true);
         if(this.stageRef != null)
         {
            this.stageRef.addEventListener(KeyboardEvent.KEY_DOWN,this.onKeyDown);
            this.stageRef.addEventListener(KeyboardEvent.KEY_UP,this.onKeyUp);
            this.stageRef.addEventListener(MouseEvent.MOUSE_UP,this.onStageUp);
            this.stageRef.addEventListener(MouseEvent.MOUSE_MOVE,this.onStageMove);
            this.stageRef.showDefaultContextMenu = false;
         }
         this.fit();
      }

      private function onRemoved(param1:Event) : void
      {
         this.open = false;
         removeEventListener(Event.ENTER_FRAME,this.onFrame);
         this.unhook();
      }

      /**
       * Let go of the stage.  It has to be the reference kept from when we
       * were added: by the time REMOVED_FROM_STAGE arrives the stage is
       * already gone from this object, and the listeners would stay on it and
       * answer the game's keys.
       */
      private function unhook() : void
      {
         if(this.stageRef != null)
         {
            this.stageRef.removeEventListener(KeyboardEvent.KEY_DOWN,this.onKeyDown);
            this.stageRef.removeEventListener(KeyboardEvent.KEY_UP,this.onKeyUp);
            this.stageRef.removeEventListener(MouseEvent.MOUSE_UP,this.onStageUp);
            this.stageRef.removeEventListener(MouseEvent.MOUSE_MOVE,this.onStageMove);
            this.stageRef.showDefaultContextMenu = true;
            try
            {
               if(this.stageRef.focus is TextField)
               {
                  this.stageRef.focus = null;
               }
            }
            catch(e:Error)
            {
            }
            this.stageRef = null;
         }
         this.mute(false);
      }

      /** Silence while the editor is open: the palette's blocks have their own sounds. */
      private function mute(param1:Boolean) : void
      {
         try
         {
            if(param1)
            {
               SoundMixer.stopAll();
               SoundMixer.soundTransform = new SoundTransform(0,0);
            }
            else
            {
               SoundMixer.soundTransform = new SoundTransform(1,0);
            }
         }
         catch(e:Error)
         {
         }
      }

      private function play() : void
      {
         EditorState.save();
         if(EditorState.layout.length == 0)
         {
            this.updateStatus("nothing built yet -- pick a block and click the level");
            return;
         }
         if(!EditorState.startSet)
         {
            EditorState.suggestStart();
            EditorState.save();
         }
         this.fixStart();
         Preloader.startLevelNum = EditorState.LEVEL_ID;
         this.unhook();
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
         this.preloader.gotoAndStop("game");
      }

      private function exit() : void
      {
         EditorState.save();
         this.unhook();
         if(this.parent != null)
         {
            this.parent.removeChild(this);
         }
      }

      // ---- whether the palette is showing ----------------------------------

      private function setPaletteOpen(param1:Boolean) : void
      {
         var open:Boolean = !param1;
         this.palette.visible = open;
         this.canvasX = open ? PAL_W + 2 : 2;
         this.canvasW = W - this.canvasX - 2;
         this.maskShape.graphics.clear();
         this.maskShape.graphics.beginFill(0x000000);
         this.maskShape.graphics.drawRect(this.canvasX,this.canvasY,this.canvasW,this.canvasH);
         this.maskShape.graphics.endFill();
         this.updateCamera();
      }

      // ---- small stuff ------------------------------------------------------

      private function swallow(param1:KeyboardEvent) : void
      {
         try
         {
            param1.preventDefault();
         }
         catch(e:Error)
         {
         }
      }

      private function buttonOf(param1:MouseEvent) : int
      {
         try
         {
            return int(param1.buttonIndex);
         }
         catch(e:Error)
         {
            return 0;
         }
      }

      private function marker(param1:uint, param2:String) : Sprite
      {
         var s:Sprite = new Sprite();
         var g:Shape = new Shape();
         g.graphics.lineStyle(1,param1,1);
         g.graphics.drawCircle(0,0,9);
         s.addChild(g);
         var cross:Shape = new Shape();
         cross.graphics.beginFill(param1,0.35);
         cross.graphics.drawCircle(0,0,9);
         cross.graphics.endFill();
         s.addChildAt(cross,0);
         var l:PixLabel = new PixLabel(param2,1,param1,PixLabel.CENTER);
         l.x = 0;
         l.y = -3;
         s.addChild(l);
         return s;
      }
   }
}
