param(
    [Parameter(Mandatory)][string] $SourceDirectory,
    [Parameter(Mandatory)][string] $WalkOutput,
    [Parameter(Mandatory)][string] $SeatOutput
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing.Common,System.Drawing.Primitives,System.Private.Windows.GdiPlus,System.Private.Windows.Core -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

public static class MioAtlas
{
    const int Width = 72;
    const int Height = 112;
    const int Columns = 9;
    const byte AlphaCut = 160;
    static readonly string[] Directions = { "down", "left", "right", "up" };
    // Source indices are row-major. -1 is a passing pose based on the idle drawing.
    static readonly int[][] Steps = {
        new[] { 0, 1, 2, -1, 7, 6, 6, -1 },
        new[] { 0, 1, 2, -1, 4, 5, 6, -1 },
        new[] { 0, 1, 2, -1, 4, 5, 6, -1 },
        new[] { 0, 1, 2, -1, 4, 5, 6, -1 },
    };
    static readonly int[] Top = { 6, 7, 6, 5, 6, 7, 6, 4 };

    static Rectangle Bounds(Bitmap source, Rectangle cell)
    {
        int left = cell.Right, top = cell.Bottom, right = -1, bottom = -1;
        for (int y = cell.Top; y < cell.Bottom; y++)
            for (int x = cell.Left; x < cell.Right; x++)
            {
                if (source.GetPixel(x, y).A < AlphaCut) continue;
                left = Math.Min(left, x);
                right = Math.Max(right, x);
                top = Math.Min(top, y);
                bottom = Math.Max(bottom, y);
            }
        if (right < left || bottom < top) throw new InvalidOperationException("Empty source cell " + cell);
        return Rectangle.FromLTRB(left, top, right + 1, bottom + 1);
    }

    static Rectangle Cell(Bitmap source, int index, int columns, int rows)
    {
        int x = index % columns, y = index / columns;
        Rectangle area = Rectangle.FromLTRB(source.Width * x / columns, source.Height * y / rows,
            source.Width * (x + 1) / columns, source.Height * (y + 1) / rows);
        Rectangle result = Bounds(source, area);
        if ((x > 0 && result.Left <= area.Left + 1) || (x < columns - 1 && result.Right >= area.Right - 1) ||
            (y > 0 && result.Top <= area.Top + 1) || (y < rows - 1 && result.Bottom >= area.Bottom - 1) ||
            result.Height < area.Height * 0.55)
            throw new InvalidOperationException("Figure overlaps gutter or is incomplete at cell " + index + ": " + result);
        return result;
    }

    static double HeadCenter(Bitmap source, Rectangle figure)
    {
        var area = new Rectangle(figure.Left, figure.Top + figure.Height / 8, figure.Width, figure.Height / 4);
        Rectangle head = Bounds(source, area);
        return (head.Left + head.Right) * 0.5;
    }

    static void Draw(Bitmap output, Bitmap source, Rectangle figure, Rectangle box, int top, double headCenter)
    {
        int drawnHeight = box.Height - top;
        int drawnWidth = (int)Math.Round(figure.Width * (double)drawnHeight / figure.Height);
        if (drawnWidth >= box.Width - 2) throw new InvalidOperationException("Pose exceeds frame width");
        int left = (int)Math.Round(box.Width * 0.5 + (figure.Left - headCenter) * drawnHeight / figure.Height);
        left = Math.Clamp(left, 1, box.Width - drawnWidth - 1);
        for (int y = 0; y < drawnHeight; y++)
            for (int x = 0; x < drawnWidth; x++)
            {
                int sx = figure.Left + (int)((x + 0.5) * figure.Width / drawnWidth);
                int sy = figure.Top + (int)((y + 0.5) * figure.Height / drawnHeight);
                Color ink = source.GetPixel(sx, sy);
                if (ink.A >= AlphaCut)
                    output.SetPixel(box.X + left + x, box.Y + top + y, Color.FromArgb(255, ink.R, ink.G, ink.B));
            }
    }

    static void HideFarHairClip(Bitmap atlas, Rectangle pose)
    {
        // Mio's clip is on her left. The right-facing pose only shows hair on this side.
        for (int y = 21; y <= 31; y++)
            for (int x = 37; x <= 46; x++)
            {
                Color ink = atlas.GetPixel(pose.X + x, pose.Y + y);
                if (ink.A == 0 || ink.R < 155 || ink.R - ink.G < 45 || ink.G - ink.B < 21) continue;
                Color hair = atlas.GetPixel(pose.X + x - 8, pose.Y + y - 5);
                if (hair.A != 0) atlas.SetPixel(pose.X + x, pose.Y + y, hair);
            }
    }

    public static void Pack(string sourceDirectory, string walkOutput, string seatOutput)
    {
        using var stand = new Bitmap(Path.Combine(sourceDirectory, "stand.png"));
        using var atlas = new Bitmap(Width * Columns, Height * 4, PixelFormat.Format32bppArgb);
        for (int direction = 0; direction < 4; direction++)
        {
            Rectangle idle = Cell(stand, direction, 4, 1);
            Draw(atlas, stand, idle, new Rectangle(0, direction * Height, Width, Height), 6, HeadCenter(stand, idle));
            using var stride = new Bitmap(Path.Combine(sourceDirectory, Directions[direction] + ".png"));
            for (int phase = 0; phase < 8; phase++)
            {
                int index = Steps[direction][phase];
                Bitmap sheet = index < 0 ? stand : stride;
                Rectangle pose = index < 0 ? idle : Cell(stride, index, 4, 2);
                var box = new Rectangle((phase + 1) * Width, direction * Height, Width, Height);
                Draw(atlas, sheet, pose, box, Top[phase], HeadCenter(sheet, pose));
                if (direction == 2 && index >= 0) HideFarHairClip(atlas, box);
            }
        }
        atlas.Save(walkOutput, ImageFormat.Png);
        using var seated = new Bitmap(Path.Combine(sourceDirectory, "sit.png"));
        using var seat = new Bitmap(62, 104, PixelFormat.Format32bppArgb);
        Rectangle seatedFigure = Bounds(seated, new Rectangle(Point.Empty, seated.Size));
        Draw(seat, seated, seatedFigure, new Rectangle(Point.Empty, seat.Size), 3, HeadCenter(seated, seatedFigure));
        seat.Save(seatOutput, ImageFormat.Png);
    }
}
'@

[MioAtlas]::Pack([IO.Path]::GetFullPath($SourceDirectory), [IO.Path]::GetFullPath($WalkOutput), [IO.Path]::GetFullPath($SeatOutput))
