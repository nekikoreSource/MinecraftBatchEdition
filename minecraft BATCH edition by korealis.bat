<# :
@echo off
rem Copyright (c) 2026 korealis. All rights reserved.
set "SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex (Get-Content -Raw -LiteralPath $env:SELF)"
if errorlevel 1 pause
exit /b
#>
$code = @'
using System;
using System.Text;
using System.Diagnostics;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class Craft {
  [DllImport("kernel32")] static extern IntPtr GetStdHandle(int n);
  [DllImport("kernel32")] static extern bool GetConsoleMode(IntPtr h, out int m);
  [DllImport("kernel32")] static extern bool SetConsoleMode(IntPtr h, int m);
  [DllImport("user32")] static extern short GetAsyncKeyState(int key);
  [DllImport("user32")] static extern bool GetCursorPos(out Point p);
  [DllImport("user32")] static extern bool SetCursorPos(int x, int y);
  [DllImport("user32")] static extern IntPtr GetForegroundWindow();
  [StructLayout(LayoutKind.Sequential)] struct Point { public int X, Y; }

  const int N = 256, T = 48, Sea = 13;
  static byte[] W = new byte[N*N*T];
  static string[] Block = "Air,Grass,Dirt,Stone,Sand,Water,Log,Leaves,Snow,Planks,Ice,Bedrock,Cobblestone,Coal Ore,Iron Ore,Gold Ore,Diamond Ore,Crafting Table,Furnace,Wool,Sandstone,TNT,Bookshelf,Iron Block,Gold Block,Diamond Block".Split(',');
  static int[] Color = {0,0x79C05A,0x866043,0x7F7F7F,0xDBD3A0,0x2F55D4,0x665130,0x3A7A24,0xF0FBFB,0xB8945F,0x9DBDFF,0x333333,0x6A6A6A,0x3C3C3C,0xC9A184,0xE8D44D,0x5DECF5,0x9A5B2E,0x555560,0xEEEEEE,0xE3D9A8,0xDB3A1E,0x8A6B3F,0xDDDDDD,0xF5DE40,0x62E5DA};
  static double[] Hard = {0,0.7,0.6,6,0.6,0,2,0.3,0.7,2,0.6,-1,7,9,9,9,9,2.5,9,0.8,4,0.2,2,12,9,12};

  class Mob { public int Kind, Hp; public double X, Y, Z, Vy, Dir, Think, Hurt, Hit; }
  static string[] MobName = { "Pig", "Cow", "Sheep", "Chicken", "Zombie", "Skeleton", "Spider", "Creeper" };
  static int[] MobColor = { 0xF0A5A2, 0x4A3628, 0xEDEDED, 0xFFFFFF, 0x3F7A3A, 0xC8C8C8, 0x35302C, 0x55C04A };
  static string[] Drop = { "Raw Porkchop", "Leather", "Wool", "Feather", "Rotten Flesh", "Bone", "String", "Gunpowder" };

  static List<string> Recipes() {
    var l = new List<string>((
      "Planks*4:Log;Stick*4:Planks*2;Crafting Table:Planks*4;Furnace:Cobblestone*8@T;Torch*4:Coal,Stick;Torch*4:Charcoal,Stick;" +
      "Sandstone:Sand*4;TNT:Gunpowder*5,Sand*4@T;Bookshelf:Planks*6,Book*3@T;Wool:String*4;Bed:Wool*3,Planks*3@T;Paper*3:Sugar Cane*3@T;" +
      "Book:Paper*3;Chest:Planks*8@T;Ladder*2:Stick*7@T;Fence*2:Stick*6@T;Fence Gate:Stick*4,Planks*2@T;Wooden Door:Planks*6@T;Iron Door:Iron Ingot*6@T;" +
      "Trapdoor*2:Planks*6@T;Wooden Stairs*4:Planks*6@T;Cobblestone Stairs*4:Cobblestone*6@T;Stone Slab*3:Stone*3@T;Wooden Slab*3:Planks*3@T;" +
      "Sign:Planks*6,Stick@T;Boat:Planks*5@T;Bowl*4:Planks*3@T;Bucket:Iron Ingot*3@T;Shears:Iron Ingot*2;Flint and Steel:Iron Ingot,Flint;Flint:Sand*4;" +
      "Bow:Stick*3,String*3@T;Arrow*4:Flint,Stick,Feather@T;Bone Meal*3:Bone;Fishing Rod:Stick*3,String*2@T;Lever:Stick,Cobblestone;Button:Stone*2;" +
      "Minecart:Iron Ingot*5@T;Rail*16:Iron Ingot*6,Stick@T;Glass:Sand,Coal@F;Stone:Cobblestone,Coal@F;Charcoal:Log*2@F;Glass Pane*16:Glass*6@T;" +
      "Iron Ingot:Iron Ore,Coal@F;Gold Ingot:Gold Ore,Coal@F;Cooked Porkchop:Raw Porkchop,Coal@F;" +
      "Iron Block:Iron Ingot*9@T;Gold Block:Gold Ingot*9@T;Diamond Block:Diamond*9@T;Iron Ingot*9:Iron Block;Gold Ingot*9:Gold Block;Diamond*9:Diamond Block").Split(';'));
    string[] tool = { "Wooden", "Stone", "Iron", "Golden", "Diamond" }, mat = { "Planks", "Cobblestone", "Iron Ingot", "Gold Ingot", "Diamond" };
    string[] kind = { "Pickaxe", "Axe", "Shovel", "Hoe", "Sword" }; int[] m = { 3, 3, 1, 2, 2 }, st = { 2, 2, 2, 2, 1 };
    for (int t = 0; t < 5; t++) for (int k = 0; k < 5; k++)
      l.Add(tool[t] + " " + kind[k] + ":" + mat[t] + "*" + m[k] + ",Stick*" + st[k] + "@T");
    string[] ar = { "Leather", "Iron", "Golden", "Diamond" }, am = { "Leather", "Iron Ingot", "Gold Ingot", "Diamond" },
      piece = { "Helmet", "Chestplate", "Leggings", "Boots" }; int[] cost = { 5, 8, 7, 4 };
    for (int t = 0; t < 4; t++) for (int k = 0; k < 4; k++) l.Add(ar[t] + " " + piece[k] + ":" + am[t] + "*" + cost[k] + "@T");
    return l;
  }

  static Dictionary<string,int> Inv = new Dictionary<string,int>();
  static string[] Bar = new string[9];
  static int Count(string n) { int v; return n != null && Inv.TryGetValue(n, out v) ? v : 0; }
  static void Give(string n, int k) {
    if (Creative && k < 0) return;
    Inv[n] = Count(n) + k;
    if (Inv[n] <= 0) Inv.Remove(n);
    else if (Array.IndexOf(Bar, n) < 0) { int e = Array.FindIndex(Bar, b => Count(b) == 0); if (e >= 0) Bar[e] = n; }
  }
  static string[] Part(string p, out int n) { var a = p.Split('*'); n = a.Length > 1 ? int.Parse(a[1]) : 1; return a; }
  static bool Near(int id) {
    for (int a = -4; a <= 4; a++) for (int b = -3; b <= 3; b++) for (int c = -4; c <= 4; c++)
      if (Get((int)x+a, (int)y+b, (int)z+c) == id) return true;
    return false;
  }
  static string Craftit(string rec) {
    var at = rec.Split('@'); var io = at[0].Split(':');
    if (at.Length > 1 && !Near(at[1] == "T" ? 17 : 18)) return "Stand near a " + (at[1] == "T" ? "Crafting Table" : "Furnace");
    foreach (var p in io[1].Split(',')) { int n; var a = Part(p, out n); if (Count(a[0]) < n) return "Need " + n + " " + a[0]; }
    foreach (var p in io[1].Split(',')) { int n; var a = Part(p, out n); Give(a[0], -n); }
    int made; var o = Part(io[0], out made); Give(o[0], made);
    return "Made " + o[0];
  }
  static int Tier(string item, string kind) {
    if (item == null || Count(item) == 0 || !item.EndsWith(" " + kind)) return 0;
    return item.StartsWith("Stone") ? 2 : item.StartsWith("Iron") ? 3 : item.StartsWith("Diamond") ? 4 : 1;
  }

  static int Get(int x, int y, int z) {
    if (y >= T) return 0;
    if (y < 0) return 11;
    return W[((z&(N-1))*N + (x&(N-1)))*T + y];
  }
  static void Put(int x, int y, int z, int b) {
    if (y > 0 && y < T) W[((z&(N-1))*N + (x&(N-1)))*T + y] = (byte)b;
  }
  static bool Solid(int b) { return b != 0 && b != 5; }

  static float[] Noise(Random r, int first, int last) {
    var o = new float[N*N]; float amp = 1f, total = 0f;
    for (int step = first; step >= last; step /= 2) {
      int g = N / step;
      var v = new float[g*g];
      for (int i = 0; i < v.Length; i++) v[i] = (float)r.NextDouble();
      for (int y = 0; y < N; y++) for (int x = 0; x < N; x++) {
        int x0 = x/step, y0 = y/step, x1 = (x0+1)%g, y1 = (y0+1)%g;
        float fx = (x%step)/(float)step, fy = (y%step)/(float)step;
        fx = fx*fx*(3-2*fx); fy = fy*fy*(3-2*fy);
        float a = v[y0*g+x0] + (v[y0*g+x1]-v[y0*g+x0])*fx;
        float b = v[y1*g+x0] + (v[y1*g+x1]-v[y1*g+x0])*fx;
        o[y*N+x] += (a + (b-a)*fy) * amp;
      }
      total += amp; amp *= 0.5f;
    }
    for (int i = 0; i < o.Length; i++) o[i] /= total;
    return o;
  }

  static void Build(int seed) {
    var r = new Random(seed);
    var land = Noise(r, 64, 4); var temp = Noise(r, 128, 32); var wet = Noise(r, 64, 16);
    Array.Clear(W, 0, W.Length);
    for (int z = 0; z < N; z++) for (int x = 0; x < N; x++) {
      int i = z*N+x, h = Math.Max(3, Math.Min(38, (int)(land[i]*land[i]*48)));
      bool cold = temp[i] < 0.4f, desert = temp[i] > 0.6f && wet[i] < 0.5f;
      int top = h <= Sea || desert ? 4 : h > 26 ? (h > 31 ? 8 : 3) : cold ? 8 : 1;
      W[i*T] = 11;
      for (int y = 1; y <= h; y++) Put(x, y, z, y < h-3 ? 3 : y < h ? (top == 4 ? 4 : top == 3 ? 3 : 2) : top);
      for (int y = h+1; y <= Sea; y++) Put(x, y, z, y == Sea && cold ? 10 : 5);
    }
    int[] veins = { 2500, 1500, 300, 200 }, deep = { 40, 24, 14, 10 };
    for (int o = 0; o < 4; o++) for (int t = 0; t < veins[o]; t++) {
      int x = r.Next(N), z = r.Next(N), y = 1 + r.Next(deep[o]);
      for (int k = 0; k < 6; k++) { int a = x+r.Next(2), b = y+r.Next(2), c = z+r.Next(2); if (Get(a,b,c) == 3) Put(a,b,c,13+o); }
    }
    for (int t = 0; t < 1500; t++) {
      int x = r.Next(N), z = r.Next(N), g = T-1;
      while (g > 0 && Get(x, g, z) == 0) g--;
      int ground = Get(x, g, z);
      if ((ground != 1 && ground != 8) || g > T-9 || wet[z*N+x] < 0.45f) continue;
      for (int y = 3; y <= 6; y++) {
        int s = y < 5 ? 2 : 1;
        for (int dz = -s; dz <= s; dz++) for (int dx = -s; dx <= s; dx++)
          if (Math.Abs(dx) + Math.Abs(dz) < s*2 && Get(x+dx, g+y, z+dz) == 0) Put(x+dx, g+y, z+dz, 7);
      }
      for (int y = 1; y <= 5; y++) Put(x, g+y, z, 6);
    }
  }

  struct Hit { public int X, Y, Z, PX, PY, PZ, Face, Id; public double Dist; }

  static bool Cast(double ox, double oy, double oz, double dx, double dy, double dz, double max, bool water, out Hit h) {
    h = new Hit();
    int x = (int)Math.Floor(ox), y = (int)Math.Floor(oy), z = (int)Math.Floor(oz);
    int sx = dx < 0 ? -1 : 1, sy = dy < 0 ? -1 : 1, sz = dz < 0 ? -1 : 1;
    double ax = Math.Abs(1/(dx == 0 ? 1e-9 : dx)), ay = Math.Abs(1/(dy == 0 ? 1e-9 : dy)), az = Math.Abs(1/(dz == 0 ? 1e-9 : dz));
    double tx = (dx < 0 ? ox-x : x+1-ox)*ax, ty = (dy < 0 ? oy-y : y+1-oy)*ay, tz = (dz < 0 ? oz-z : z+1-oz)*az;
    while (true) {
      int lx = x, ly = y, lz = z, face; double d;
      if (tx < ty && tx < tz) { x += sx; d = tx; tx += ax; face = 0; }
      else if (ty < tz) { y += sy; d = ty; ty += ay; face = 1; }
      else { z += sz; d = tz; tz += az; face = 2; }
      if (d > max || (y >= T && sy > 0)) return false;
      int b = Get(x, y, z);
      if (b != 0 && (water || b != 5)) {
        h.X = x; h.Y = y; h.Z = z; h.PX = lx; h.PY = ly; h.PZ = lz; h.Face = face; h.Id = b; h.Dist = d;
        return true;
      }
    }
  }

  static double Box(double[] o, double[] d, double[] lo, double[] hi) {
    double near = 0, far = 1e9;
    for (int i = 0; i < 3; i++) {
      double inv = 1/(d[i] == 0 ? 1e-9 : d[i]);
      double a = (lo[i]-o[i])*inv, b = (hi[i]-o[i])*inv;
      near = Math.Max(near, Math.Min(a, b)); far = Math.Min(far, Math.Max(a, b));
    }
    return near <= far ? near : -1;
  }

  static int Shade(int rgb, double light, double fog) {
    int r = (int)(Math.Min(255, ((rgb>>16)&255)*light)*(1-fog) + 185*fog);
    int g = (int)(Math.Min(255, ((rgb>>8)&255)*light)*(1-fog) + 209*fog);
    int b = (int)(Math.Min(255, (rgb&255)*light)*(1-fog) + 255*fog);
    return ((r & 0xF8) << 16) | ((g & 0xF8) << 8) | (b & 0xF8) | 1;
  }

  static double x, y, z, vy, peak, yaw, pitch = -0.2;
  static int health = 20, food = 20;
  static void Spawn(Random r) {
    for (int i = 0; i < 5000; i++) {
      int a = r.Next(N), c = r.Next(N), g = T-1;
      while (g > 0 && Get(a, g, c) == 0) g--;
      x = a+0.5; z = c+0.5; y = g+1;
      int b = Get(a, g, c);
      if (b == 1 || b == 4 || b == 8) break;
    }
    vy = 0; peak = y; health = 20; food = 20; Inv.Clear(); Bar = new string[9];
  }
  static bool Fits(double a, double b, double c) {
    for (int i = (int)Math.Floor(a-0.3); i <= (int)Math.Floor(a+0.3); i++)
    for (int j = (int)Math.Floor(b); j <= (int)Math.Floor(b+1.79); j++)
    for (int k = (int)Math.Floor(c-0.3); k <= (int)Math.Floor(c+0.3); k++)
      if (Solid(Get(i, j, k))) return false;
    return true;
  }

  static bool Creative;

  static bool Key(int k) { return (GetAsyncKeyState(k) & 0x8000) != 0; }
  static int Choose(IntPtr window, string[] buttons, string note) {
    int sel = 0; bool up = true, dn = true, ok = true, esc = true;
    Console.Clear();
    while (true) {
      while (Console.KeyAvailable) Console.ReadKey(true);
      bool f = GetForegroundWindow() == window;
      bool u = f && (Key('W') || Key(38)), d = f && (Key('S') || Key(40)), e = f && (Key(13) || Key(32)), q = f && Key(27);
      if (u && !up) sel = (sel + buttons.Length - 1) % buttons.Length;
      if (d && !dn) sel = (sel + 1) % buttons.Length;
      if ((e && !ok) || (q && !esc)) {
        while (Key(13) || Key(32) || Key(27)) System.Threading.Thread.Sleep(10);
        Console.Clear();
        return q ? -1 : sel;
      }
      up = u; dn = d; ok = e; esc = q;
      string pad = new string(' ', Math.Max(0, Console.WindowWidth/2 - 16));
      var t = new StringBuilder("\x1b[H\n\n\n\x1b[38;2;121;192;90m" + pad + "   M I N E C R A F T   1 . 1\x1b[0m\n" + pad + "   BATCH edition by korealis\n" + pad + "   (c) 2026 korealis\n\n\n");
      for (int i = 0; i < buttons.Length; i++) {
        t.Append(i == sel ? "\x1b[38;2;255;255;120m" : "\x1b[38;2;170;170;170m");
        string label = buttons[i].PadLeft((26 + buttons[i].Length)/2).PadRight(26);
        t.Append(pad).Append("+--------------------------+\n").Append(pad).Append('|').Append(label).Append("|\n").Append(pad).Append("+--------------------------+\n\n");
      }
      t.Append("\x1b[0m").Append(pad).Append(note);
      Console.Write(t.ToString());
      System.Threading.Thread.Sleep(30);
    }
  }
  static bool Title(IntPtr window) {
    while (true) {
      if (Choose(window, new[] { "New World", "Quit" }, "W/S choose   Enter select") != 0) return false;
      int m = Choose(window, new[] { "Survival", "Creative", "Back" }, "Enter select   Esc back");
      if (m == 0 || m == 1) { Creative = m == 1; return true; }
    }
  }

  public static void Run() {
    IntPtr output = GetStdHandle(-11), input = GetStdHandle(-10); int outMode, inMode;
    GetConsoleMode(output, out outMode); SetConsoleMode(output, outMode | 4);
    GetConsoleMode(input, out inMode); SetConsoleMode(input, (inMode & ~0x40) | 0x90);
    Console.OutputEncoding = Encoding.UTF8;
    Console.CursorVisible = false; Console.Clear();
    IntPtr window = GetForegroundWindow();
    var rand = new Random();
    bool title = true;
    var was = new bool[256]; var down = new bool[256];
    var center = new Point(); bool grabbed = false;
    var recipes = Recipes(); var mobs = new List<Mob>();
    int slot = 0, view = 0, mine = 0, col = 0, pick = 0; bool menu = false; string msg = "Punch a tree. E opens inventory.";
    double progress = 0, swing = 0, hunger = 0, tick = 0, spawn = 0;
    var clock = Stopwatch.StartNew(); double last = 0;
    int[] bits = { 1, 8, 2, 16, 4, 32, 64, 128 };
    while (true) {
      double now = clock.Elapsed.TotalSeconds, dt = Math.Min(0.05, now - last); last = now;
      while (Console.KeyAvailable) Console.ReadKey(true);
      bool focus = GetForegroundWindow() == window;
      for (int i = 1; i < 256; i++) { was[i] = down[i]; down[i] = focus && (GetAsyncKeyState(i) & 0x8000) != 0; }
      if (title || (down[27] && !was[27])) {
        if (!Title(window)) break;
        title = false; Build(rand.Next()); Spawn(rand); mobs.Clear();
        if (Creative) for (int i = 1; i < Block.Length; i++) if (i != 5 && i != 11) Give(Block[i], 1);
        menu = false; grabbed = false; view = 0; slot = 0; progress = 0; hunger = 0; tick = 0; yaw = 0; pitch = -0.2;
        msg = Creative ? "Creative: Space up, Shift down" : "Punch a tree. E opens inventory.";
        continue;
      }
      if (Creative) { health = 20; food = 20; }
      if (down['E'] && !was['E']) { menu = !menu; grabbed = false; Console.Clear(); }
      if (menu) {
        var items = new List<string>(Inv.Keys);
        if (down['A']) { if (col != 0) pick = 0; col = 0; }
        if (down['D']) { if (col != 1) pick = 0; col = 1; }
        int len0 = col == 0 ? items.Count : recipes.Count;
        if (down['W'] && !was['W']) pick--;
        if (down['S'] && !was['S']) pick++;
        pick = Math.Max(0, Math.Min(len0-1, pick));
        for (int i = 0; i < 9; i++) if (down[49+i]) slot = i;
        if (down[13] && !was[13] && len0 > 0) {
          if (col == 1) msg = Craftit(recipes[pick]);
          else { Bar[slot] = items[pick]; msg = items[pick] + " in slot " + (slot+1); }
        }
        items = new List<string>(Inv.Keys);
        var t = new StringBuilder("\x1b[H\x1b[0m INVENTORY / CRAFTING   A/D column  W/S move  Enter use  1-9 slot  E close\x1b[K\n " + msg + "\x1b[K\n\x1b[K\n");
        int rows = Math.Max(8, Console.WindowHeight - 6);
        for (int i = 0; i < rows; i++) {
          int a = i + (col == 0 ? Math.Max(0, pick-rows+1) : 0), b = i + (col == 1 ? Math.Max(0, pick-rows+1) : 0);
          string left = a < items.Count ? (col == 0 && a == pick ? "> " : "  ") + items[a] + " x" + Inv[items[a]] : "";
          string right = b < recipes.Count ? (col == 1 && b == pick ? "> " : "  ") + recipes[b].Replace(":", " <- ").Replace("@T", " [table]").Replace("@F", " [furnace]") : "";
          t.Append(left.PadRight(30)).Append(right).Append("\x1b[K\n");
        }
        Console.Write(t.ToString()); System.Threading.Thread.Sleep(40);
        continue;
      }

      bool justGrabbed = false;
      if (!grabbed && down[1] && !was[1]) { grabbed = true; justGrabbed = true; GetCursorPos(out center); }
      if (down[9] || !focus) grabbed = false;
      if (grabbed && !justGrabbed) {
        Point m; GetCursorPos(out m);
        yaw += (m.X - center.X)*0.004; pitch -= (m.Y - center.Y)*0.004;
        SetCursorPos(center.X, center.Y);
      }
      if (down[37]) yaw -= 2*dt;
      if (down[39]) yaw += 2*dt;
      if (down[38]) pitch += 1.5*dt;
      if (down[40]) pitch -= 1.5*dt;
      pitch = Math.Max(-1.5, Math.Min(1.5, pitch));
      if (down[116] && !was[116]) view = (view+1) % 3;
      for (int i = 0; i < 9; i++) if (down[49+i]) slot = i;
      string held = Count(Bar[slot]) > 0 ? Bar[slot] : null;
      int meal = held == "Apple" || held == "Rotten Flesh" || held == "Raw Porkchop" ? 4 : held == "Cooked Porkchop" ? 8 : 0;
      if (down['F'] && !was['F'] && meal > 0 && food < 20) { Give(held, -1); food = Math.Min(20, food+meal); }

      double fw = (down['W'] ? 1 : 0) - (down['S'] ? 1 : 0), st = (down['D'] ? 1 : 0) - (down['A'] ? 1 : 0);
      bool wet = Get((int)Math.Floor(x), (int)Math.Floor(y+0.4), (int)Math.Floor(z)) == 5;
      double speed = (wet ? 2.5 : down[16] && food > 6 ? 6.5 : 4.3) * dt;
      double len = Math.Max(1, Math.Sqrt(fw*fw + st*st));
      double mx = (Math.Cos(yaw)*fw - Math.Sin(yaw)*st)/len*speed, mz = (Math.Sin(yaw)*fw + Math.Cos(yaw)*st)/len*speed;
      bool ground = !Fits(x, y-0.05, z);
      if (wet) { vy = down[32] ? 3.5 : Math.Max(-2, vy - 10*dt); peak = y; }
      else { vy -= 28*dt; if (down[32] && ground) vy = 8.5; }
      if (Creative) { vy = down[32] ? 8 : down[16] ? -8 : 0; peak = y; speed = 8*dt; mx = (Math.Cos(yaw)*fw - Math.Sin(yaw)*st)/len*speed; mz = (Math.Sin(yaw)*fw + Math.Cos(yaw)*st)/len*speed; }
      if (Fits(x+mx, y, z)) x += mx;
      if (Fits(x, y, z+mz)) z += mz;
      if (Fits(x, y+vy*dt, z)) y += vy*dt;
      else {
        if (vy < 0) {
          y = Math.Floor(y+vy*dt) + 1;
          int hurt = (int)(peak - y - 3);
          if (hurt > 0 && !wet) health -= hurt;
          peak = y;
        }
        vy = 0;
      }
      if (y > peak || ground) peak = y;

      hunger += dt * (down[16] && fw != 0 ? 3 : 1);
      if (hunger > 30) { hunger = 0; if (food > 0) food--; }
      tick += dt;
      if (tick > 4) { tick = 0; if (food >= 18 && health < 20) health++; else if (food == 0) health--; }
      if (health <= 0) { Spawn(rand); mobs.Clear(); msg = "You died"; }

      spawn += dt;
      if (spawn > 1.5 && mobs.Count < 14) {
        spawn = 0;
        double a = rand.NextDouble()*6.28, d = 14 + rand.Next(16), sx = x + Math.Cos(a)*d, sz = z + Math.Sin(a)*d;
        int g = T-1; while (g > 0 && Get((int)Math.Floor(sx), g, (int)Math.Floor(sz)) == 0) g--;
        int under = Get((int)Math.Floor(sx), g, (int)Math.Floor(sz));
        if (under == 1 || under == 8 || under == 4) {
          int k = rand.Next(8);
          mobs.Add(new Mob { Kind = k, Hp = k < 4 ? 10 : 20, X = sx, Y = g+1, Z = sz });
        }
      }
      int armor = 0;
      foreach (var n in Inv.Keys) if (n.EndsWith("Helmet") || n.EndsWith("plate") || n.EndsWith("Leggings") || n.EndsWith("Boots")) armor++;
      foreach (var m in mobs) {
        double ddx = x-m.X, ddz = z-m.Z, far = Math.Sqrt(ddx*ddx + ddz*ddz);
        bool chase = !Creative && m.Kind >= 4 && far < 16;
        m.Think -= dt; m.Hurt -= dt; m.Hit -= dt;
        if (chase) m.Dir = Math.Atan2(ddz, ddx);
        else if (m.Think < 0) { m.Think = 2 + rand.NextDouble()*3; m.Dir = rand.NextDouble()*6.28; }
        double v = (chase ? 2.6 : 0.8)*dt, nx = m.X + Math.Cos(m.Dir)*v, nz = m.Z + Math.Sin(m.Dir)*v;
        bool blocked = Solid(Get((int)Math.Floor(nx), (int)Math.Floor(m.Y), (int)Math.Floor(nz)));
        bool stand = Solid(Get((int)Math.Floor(m.X), (int)Math.Floor(m.Y-0.05), (int)Math.Floor(m.Z)));
        if (!blocked && far > 1) { m.X = nx; m.Z = nz; }
        else if (blocked && stand) m.Vy = 8;
        m.Vy = Math.Max(-20, m.Vy - 28*dt);
        double ny = m.Y + m.Vy*dt;
        if (m.Vy < 0 && Solid(Get((int)Math.Floor(m.X), (int)Math.Floor(ny), (int)Math.Floor(m.Z)))) { ny = Math.Floor(ny)+1; m.Vy = 0; }
        m.Y = ny;
        if (chase && far < 1.3 && Math.Abs(y-m.Y) < 2 && m.Hit <= 0) {
          m.Hit = 1.2; health -= Math.Max(1, (m.Kind == 7 ? 10 : 3) * (10-Math.Min(8, armor*2)) / 10);
          if (m.Kind == 7) m.Hp = 0;
        }
      }
      mobs.RemoveAll(m => m.Hp <= 0 || Math.Abs(m.X-x) + Math.Abs(m.Z-z) > 60);

      double fx = Math.Cos(pitch)*Math.Cos(yaw), fy = Math.Sin(pitch), fz = Math.Cos(pitch)*Math.Sin(yaw);
      double ex = x, ey = y+1.62, ez = z;
      Hit aim;
      bool looking = Cast(ex, ey, ez, fx, fy, fz, 5, false, out aim);
      bool breaking = grabbed && !justGrabbed && down[1];
      swing = breaking ? swing + dt*14 : 0;
      Mob target = null; double best = looking ? Math.Min(3.5, aim.Dist) : 3.5;
      foreach (var m in mobs) {
        double t = Box(new double[]{ex,ey,ez}, new double[]{fx,fy,fz}, new double[]{m.X-0.45,m.Y,m.Z-0.45}, new double[]{m.X+0.45,m.Y+1.8,m.Z+0.45});
        if (t >= 0 && t < best) { best = t; target = m; }
      }
      if (target != null && breaking && !was[1] && target.Hurt <= 0) {
        int sw = Tier(held, "Sword");
        target.Hp -= sw > 0 ? 4 + sw : 2; target.Hurt = 0.4;
        if (target.Hp <= 0) { Give(Drop[target.Kind], 1); msg = "Killed " + MobName[target.Kind]; }
        else msg = MobName[target.Kind] + " " + target.Hp + " HP";
      }
      int key = looking ? (aim.X&255) + (aim.Z&255)*256 + aim.Y*65536 : -1;
      if (breaking && target == null && looking && Hard[aim.Id] >= 0 && (!Creative || !was[1])) {
        if (key != mine) { mine = key; progress = 0; }
        int id = aim.Id;
        bool rock = id == 3 || (id >= 12 && id <= 16) || id == 18 || id == 20 || id >= 23;
        int tier = Tier(held, rock ? "Pickaxe" : id == 6 || id == 9 || id == 17 || id == 22 ? "Axe" : "Shovel");
        progress += dt * (tier > 0 ? 2 + tier*1.5 : 1) / Hard[id];
        if (Creative) { Put(aim.X, aim.Y, aim.Z, 0); progress = 0; }
        else if (progress >= 1) {
          Put(aim.X, aim.Y, aim.Z, 0); progress = 0;
          int need = id == 16 || id == 15 ? 3 : id == 14 ? 2 : rock ? 1 : 0;
          if (tier >= need) Give(id == 1 || id == 8 ? "Dirt" : id == 3 ? "Cobblestone" : id == 13 ? "Coal" : id == 16 ? "Diamond" : Block[id], 1);
          else msg = "Wrong tool, nothing dropped";
          if (id == 7 && rand.Next(8) == 0) Give("Apple", 1);
        }
      } else progress = 0;
      int bid = Array.IndexOf(Block, held);
      if (grabbed && down[2] && !was[2] && looking && bid > 0) {
        int old = Get(aim.PX, aim.PY, aim.PZ);
        Put(aim.PX, aim.PY, aim.PZ, bid);
        if (Fits(x, y, z)) Give(held, -1); else Put(aim.PX, aim.PY, aim.PZ, old);
      }

      int cw = Math.Max(40, Math.Min(240, Console.WindowWidth - 1)), ch = Math.Max(15, Math.Min(70, Console.WindowHeight - 5));
      int PW = cw*2, PH = ch*4;
      var pix = new int[PW*PH];
      double cyaw = yaw, cpitch = pitch, cx = ex, cy = ey, cz = ez;
      if (view != 0) {
        if (view == 2) { cyaw += Math.PI; cpitch = -pitch; }
        double bx = -Math.Cos(cpitch)*Math.Cos(cyaw), by = -Math.Sin(cpitch), bz = -Math.Cos(cpitch)*Math.Sin(cyaw);
        Hit wall; double back = Cast(ex, ey, ez, bx, by, bz, 4, false, out wall) ? Math.Max(0, wall.Dist-0.2) : 4;
        cx += bx*back; cy += by*back; cz += bz*back;
      }
      double sinY = Math.Sin(cyaw), cosY = Math.Cos(cyaw), sinP = Math.Sin(cpitch), cosP = Math.Cos(cpitch);
      var boxes = new List<double[]>();
      Action<double,double,double,double,double,double,int> add = (bx, by, bz, wide, lo, hi, tint) =>
        boxes.Add(new double[]{bx-wide-cx, by+lo-cy, bz-wide-cz, bx+wide-cx, by+hi-cy, bz+wide-cz, tint});
      foreach (var m in mobs) {
        double top = m.Kind == 3 ? 0.7 : m.Kind == 6 ? 0.7 : m.Kind < 3 ? 1.2 : 1.8;
        int tint = m.Hurt > 0 ? 0xFF2020 : MobColor[m.Kind];
        add(m.X, m.Y, m.Z, m.Kind == 6 ? 0.6 : m.Kind == 3 ? 0.2 : 0.3, 0, top*0.7, tint);
        add(m.X + Math.Cos(m.Dir)*0.25, m.Y, m.Z + Math.Sin(m.Dir)*0.25, 0.22, top*0.6, top, m.Hurt > 0 ? tint : tint & 0xDFDFDF);
      }
      if (view != 0) { add(x,y,z,0.25,1.4,1.9,0xB98466); add(x,y,z,0.3,0.7,1.4,0x00AAAA); add(x,y,z,0.2,0,0.7,0x463AA5); }
      Parallel.For(0, PH, py => {
        for (int px = 0; px < PW; px++) {
          double u = (px - PW/2.0)/(PW/2.0)*0.85, v = (PH/2.0 - py)/(PW/2.0)*0.85;
          double dx = cosP*cosY - sinY*u - sinP*cosY*v, dy = sinP + cosP*v, dz = cosP*sinY + cosY*u - sinP*sinY*v;
          Hit h; double dist = 1e9; int c = 0;
          if (Cast(cx, cy, cz, dx, dy, dz, 70, true, out h)) {
            dist = h.Dist;
            int rgb = Color[h.Id];
            if (h.Id == 1 && h.Face != 1 && cy + dy*h.Dist - h.Y < 0.75) rgb = Color[2];
            double light = h.Face == 1 ? 1.0 : h.Face == 0 ? 0.8 : 0.65;
            double a = cx + dx*h.Dist, b = cy + dy*h.Dist, q = cz + dz*h.Dist;
            int grain = ((int)Math.Floor(a*4+0.001)*7 + (int)Math.Floor(b*4+0.001)*13 + (int)Math.Floor(q*4+0.001)*5) & 3;
            light *= 0.92 + grain*0.05;
            if (looking && h.X == aim.X && h.Y == aim.Y && h.Z == aim.Z)
              light *= progress > 0 && grain < progress*4 ? 0.35 : 1.25;
            c = Shade(rgb, light, Math.Pow(dist/70, 3));
          }
          double[] o = { 0, 0, 0 }, d = { dx, dy, dz };
          foreach (var s in boxes) {
            double t = Box(o, d, new double[]{s[0],s[1],s[2]}, new double[]{s[3],s[4],s[5]});
            if (t >= 0 && t < dist) { dist = t; c = Shade((int)s[6], dy*t > s[4]-0.05 ? 1.1 : 0.85, 0); }
          }
          if (view == 0) {
            double hx = (px - PW*0.72)/(double)PW, hy = (py - PH*0.62)/(double)PH;
            double wave = Math.Sin(swing)*0.07;
            hx += wave; hy -= wave;
            if (hy > 0 && hy < 0.6 && hx - hy*0.45 > 0 && hx - hy*0.45 < 0.11) c = Shade(0xB98466, hx - hy*0.45 < 0.04 ? 0.7 : 1, 0);
            if (held != null && hx > -0.05 && hx < 0.07 && hy > -0.1 && hy < 0.07)
              c = Shade(bid > 0 ? Color[bid] : held.StartsWith("Diamond") ? 0x62E5DA : held == "Apple" ? 0xD02020 : 0x9A7B4F, hy < -0.05 ? 1.2 : 0.85, 0);
          }
          pix[py*PW+px] = c;
        }
      });
      var sb = new StringBuilder("\x1b[H");
      for (int row = 0; row < ch; row++) {
        int prev = -1;
        for (int cc = 0; cc < cw; cc++) {
          if (view == 0 && row == ch/2 && cc == cw/2) { sb.Append("\x1b[38;2;255;255;255m+"); prev = -1; continue; }
          int mask = 0, c = 0;
          for (int i = 0; i < 8; i++) {
            int p = pix[(row*4 + i/2)*PW + cc*2 + i%2];
            if (p != 0) { mask |= bits[i]; c = p; }
          }
          if (mask != 0 && c != prev) {
            sb.Append("\x1b[38;2;").Append((c>>16)&255).Append(';').Append((c>>8)&255).Append(';').Append(c&255).Append('m');
            prev = c;
          }
          sb.Append(mask == 0 ? ' ' : (char)(0x2800 + mask));
        }
        sb.Append('\n');
      }
      sb.Append("\x1b[0m\x1b[KHealth ").Append(Math.Max(0, health)).Append("/20   Food ").Append(food).Append("/20\n\x1b[K");
      sb.Append("   Armor ").Append(armor).Append("   ").Append(msg).Append("\n\x1b[K");
      for (int i = 0; i < 9; i++) sb.Append(i == slot ? "[" : " ").Append(i+1).Append(' ').Append(Count(Bar[i]) > 0 ? Bar[i] + (Creative ? "" : " " + Count(Bar[i])) : "-").Append(i == slot ? "]" : " ");
      sb.Append("\n\x1b[K").Append(grabbed ? "Tab free mouse" : "CLICK to grab mouse").Append(" | E inventory/craft | F eat | F5 view | Esc title screen");
      Console.Write(sb.ToString());
    }
    SetConsoleMode(input, inMode); Console.Write("\x1b[0m"); Console.Clear(); Console.CursorVisible = true;
  }
}
'@
Add-Type -TypeDefinition $code
try { [Craft]::Run() } catch { Write-Host $_; Read-Host 'Crashed. Copy the text above, then press Enter' }
