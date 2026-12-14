import os
from PIL import Image, ImageDraw, ImageFont

def generate_ruby_icon(size, output_path):
    # Create image with transparent background
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    
    # Center and radius
    cx, cy = size / 2.0, size / 2.0
    r = size * 0.42
    
    # Ruby polygon points (faceted gemstone shape)
    # Table (top flat edge)
    top_width = r * 0.5
    table_pts = [
        (cx - top_width/2, cy - r * 0.8),
        (cx + top_width/2, cy - r * 0.8),
        (cx + r * 0.7, cy - r * 0.2),
        (cx - r * 0.7, cy - r * 0.2),
    ]
    
    # Facets (gradients / shades of red)
    # Top table
    draw.polygon(table_pts, fill=(255, 80, 100, 255))
    
    # Upper facets
    draw.polygon([table_pts[0], table_pts[1], (cx + r * 0.9, cy), (cx + top_width/2, cy - r * 0.8)], fill=(220, 40, 60, 255))
    draw.polygon([table_pts[0], table_pts[3], (cx - r * 0.9, cy), (cx - top_width/2, cy - r * 0.8)], fill=(250, 100, 120, 255))
    
    # Lower pavilion facets converging to bottom point
    bottom_tip = (cx, cy + r * 1.0)
    right_mid = (cx + r * 0.9, cy)
    left_mid = (cx - r * 0.9, cy)
    
    draw.polygon([table_pts[2], right_mid, bottom_tip], fill=(180, 20, 40, 255))
    draw.polygon([table_pts[3], left_mid, bottom_tip], fill=(140, 10, 30, 255))
    draw.polygon([right_mid, (cx, cy + r * 0.3), bottom_tip], fill=(200, 30, 50, 255))
    draw.polygon([left_mid, (cx, cy + r * 0.3), bottom_tip], fill=(160, 15, 35, 255))
    draw.polygon([table_pts[2], table_pts[1], right_mid], fill=(230, 50, 70, 255))
    draw.polygon([table_pts[3], table_pts[0], left_mid], fill=(210, 40, 60, 255))

    # Outer golden/silver glowing border ring
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(255, 215, 0, 220), width=max(2, int(size * 0.03)))

    # Draw math symbols (+, -, ×, ÷) in 4 quadrants inside the ruby
    # We can draw them cleanly using simple text or vector shapes
    font_size = int(size * 0.22)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", font_size)
    except:
        font = ImageFont.load_default()

    # Positions for 4 symbols: Top (+), Left (-), Right (×), Bottom (÷)
    # Using white color with strong contrast
    symbol_color = (255, 255, 255, 255)
    
    # Top: +
    draw.text((cx - font_size * 0.35, cy - r * 0.55), "+", fill=symbol_color, font=font)
    # Left: -
    draw.text((cx - r * 0.55, cy - font_size * 0.5), "-", fill=symbol_color, font=font)
    # Right: ×
    draw.text((cx + r * 0.25, cy - font_size * 0.5), "×", fill=symbol_color, font=font)
    # Bottom: ÷
    draw.text((cx - font_size * 0.35, cy + r * 0.15), "÷", fill=symbol_color, font=font)

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    img.save(output_path, "PNG")
    print(f"Generated {output_path} ({size}x{size})")

if __name__ == "__main__":
    densities = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    
    res_dir = "/home/tiagorabelo/rubix/android/app/src/main/res"
    for density, size in densities.items():
        out_path = os.path.join(res_dir, density, "ic_launcher.png")
        generate_ruby_icon(size, out_path)
        # Also generate ic_launcher_round.png
        out_round_path = os.path.join(res_dir, density, "ic_launcher_round.png")
        generate_ruby_icon(size, out_round_path)
