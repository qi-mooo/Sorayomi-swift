import os
import urllib.request
import subprocess
import json

def run_command(command):
    subprocess.run(command, shell=True, check=True)

def main():
    base_dir = "Assets.xcassets/AppIcon.appiconset"
    os.makedirs(base_dir, exist_ok=True)
    
    icon_url = "https://raw.githubusercontent.com/ZhanZiyuan/tachiyomi/master/.idea/icon.png"
    source_icon = "tachiyomi_icon.png"
    
    print("Downloading icon...")
    # urllib.request.urlretrieve(icon_url, source_icon)
    run_command(f"curl -k -L -A 'Mozilla/5.0' -o {source_icon} {icon_url}")
    
    # Define sizes - Specific sizes for minimal footprint
    images = [
        {"size": "20x20", "idiom": "iphone", "filename": "Icon-20@2x.png", "scale": "2x", "width": 40},
        {"size": "20x20", "idiom": "iphone", "filename": "Icon-20@3x.png", "scale": "3x", "width": 60},
        {"size": "29x29", "idiom": "iphone", "filename": "Icon-29@2x.png", "scale": "2x", "width": 58},
        {"size": "29x29", "idiom": "iphone", "filename": "Icon-29@3x.png", "scale": "3x", "width": 87},
        {"size": "40x40", "idiom": "iphone", "filename": "Icon-40@2x.png", "scale": "2x", "width": 80},
        {"size": "40x40", "idiom": "iphone", "filename": "Icon-40@3x.png", "scale": "3x", "width": 120},
        {"size": "60x60", "idiom": "iphone", "filename": "Icon-60@2x.png", "scale": "2x", "width": 120},
        {"size": "60x60", "idiom": "iphone", "filename": "Icon-60@3x.png", "scale": "3x", "width": 180}
    ]
    
    contents = {
        "images": [],
        "info": {
            "version": 1,
            "author": "xcode"
        }
    }
    
    print("Resizing icons...")
    for img in images:
        filename = img["filename"]
        width = img["width"]
        filepath = os.path.join(base_dir, filename)
        
        # Use sips to resize
        run_command(f"sips -z {width} {width} {source_icon} --out {filepath}")
        
        # Add to contents.json
        entry = {
            "size": img["size"],
            "idiom": img["idiom"],
            "filename": filename,
            "scale": img["scale"]
        }
        contents["images"].append(entry)
        
    # Write Contents.json
    with open(os.path.join(base_dir, "Contents.json"), "w") as f:
        json.dump(contents, f, indent=2)
        
    print("Done!")
    
    # Cleanup
    if os.path.exists(source_icon):
        os.remove(source_icon)

if __name__ == "__main__":
    main()
