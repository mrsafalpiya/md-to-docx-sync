using System.Buffers.Binary;

namespace md_to_docx_sync.Services;

/// <summary>
/// Reads an image's pixel width and height from its file header, without decoding the image.
/// Supports PNG, JPEG, GIF, BMP and TIFF, the formats DOCX image parts accept.
/// </summary>
public static class ImageDimensions
{
    public static (int width, int height) Read(string imagePath)
    {
        using var stream = File.OpenRead(imagePath);
        using var reader = new BinaryReader(stream);

        var header = reader.ReadBytes(26);
        stream.Position = 0;

        (int width, int height)? result;
        try
        {
            result = header switch
            {
                [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, ..] => ReadPng(header),
                [0xFF, 0xD8, ..] => ReadJpeg(reader),
                [0x47, 0x49, 0x46, 0x38, ..] => ReadGif(header),
                [0x42, 0x4D, ..] => ReadBmp(header),
                [0x49, 0x49, 0x2A, 0x00, ..] => ReadTiff(reader, littleEndian: true),
                [0x4D, 0x4D, 0x00, 0x2A, ..] => ReadTiff(reader, littleEndian: false),
                _ => throw new InvalidDataException(
                    $"Unsupported image format: '{imagePath}'. Supported formats are PNG, JPEG, GIF, BMP and TIFF.")
            };
        }
        catch (EndOfStreamException)
        {
            result = null; // truncated or corrupt file
        }

        if (result is not { width: > 0, height: > 0 } dims)
        {
            throw new InvalidDataException($"Could not read the dimensions of image '{imagePath}'.");
        }
        return dims;
    }

    // PNG: the IHDR chunk always comes first; width and height are big-endian at offsets 16 and 20.
    private static (int, int)? ReadPng(byte[] h)
    {
        if (h.Length < 24) return null;
        return (BinaryPrimitives.ReadInt32BigEndian(h.AsSpan(16)), BinaryPrimitives.ReadInt32BigEndian(h.AsSpan(20)));
    }

    // GIF: logical screen width and height are little-endian uint16 at offsets 6 and 8.
    private static (int, int)? ReadGif(byte[] h)
    {
        if (h.Length < 10) return null;
        return (BinaryPrimitives.ReadUInt16LittleEndian(h.AsSpan(6)), BinaryPrimitives.ReadUInt16LittleEndian(h.AsSpan(8)));
    }

    // BMP: the DIB header starts at offset 14; its size tells the OS/2 core header (16-bit dimensions)
    // apart from BITMAPINFOHEADER and later (32-bit dimensions; negative height means top-down rows).
    private static (int, int)? ReadBmp(byte[] h)
    {
        if (h.Length < 26) return null;
        var dibSize = BinaryPrimitives.ReadInt32LittleEndian(h.AsSpan(14));
        if (dibSize == 12)
        {
            return (BinaryPrimitives.ReadUInt16LittleEndian(h.AsSpan(18)), BinaryPrimitives.ReadUInt16LittleEndian(h.AsSpan(20)));
        }
        var width = BinaryPrimitives.ReadInt32LittleEndian(h.AsSpan(18));
        var height = BinaryPrimitives.ReadInt32LittleEndian(h.AsSpan(22));
        return (Math.Abs(width), Math.Abs(height));
    }

    // JPEG: walk the marker segments until a start-of-frame (SOFn) marker, which holds the dimensions.
    private static (int, int)? ReadJpeg(BinaryReader r)
    {
        var s = r.BaseStream;
        s.Position = 2;
        while (s.Position < s.Length)
        {
            // Markers are 0xFF followed by a code; any number of 0xFF fill bytes may precede the code.
            if (r.ReadByte() != 0xFF) return null;
            byte marker;
            do { marker = r.ReadByte(); } while (marker == 0xFF);

            // Standalone markers without a length field.
            if (marker is 0x01 or (>= 0xD0 and <= 0xD7)) continue;
            if (marker is 0xD9 or 0xDA) return null; // end of image / start of scan before any frame

            var length = ReadUInt16BigEndian(r);
            if (length < 2) return null;

            // SOF0–SOF15, excluding DHT (C4), JPG (C8) and DAC (CC).
            if (marker is >= 0xC0 and <= 0xCF and not 0xC4 and not 0xC8 and not 0xCC)
            {
                r.ReadByte(); // sample precision
                var height = ReadUInt16BigEndian(r);
                var width = ReadUInt16BigEndian(r);
                return (width, height);
            }

            s.Position += length - 2;
        }
        return null;
    }

    // TIFF: read the first image file directory and pick up ImageWidth (256) and ImageLength (257).
    private static (int, int)? ReadTiff(BinaryReader r, bool littleEndian)
    {
        var s = r.BaseStream;
        uint U32() => littleEndian ? r.ReadUInt32() : BinaryPrimitives.ReverseEndianness(r.ReadUInt32());
        ushort U16() => littleEndian ? r.ReadUInt16() : BinaryPrimitives.ReverseEndianness(r.ReadUInt16());

        s.Position = 4;
        var ifdOffset = U32();
        if (ifdOffset + 2 > s.Length) return null;
        s.Position = ifdOffset;

        int width = 0, height = 0;
        var entryCount = U16();
        for (var i = 0; i < entryCount && s.Position + 12 <= s.Length; i++)
        {
            var entryStart = s.Position;
            var tag = U16();
            var type = U16();
            U32(); // value count

            // SHORT (3) values sit in the first two bytes of the 4-byte value field; LONG (4) uses all four.
            if (tag is 256 or 257 && type is 3 or 4)
            {
                int value = type == 3 ? U16() : (int)U32();
                if (tag == 256) width = value; else height = value;
                if (width > 0 && height > 0) break;
            }
            s.Position = entryStart + 12;
        }
        return (width, height);
    }

    private static ushort ReadUInt16BigEndian(BinaryReader r) =>
        BinaryPrimitives.ReverseEndianness(r.ReadUInt16());
}
