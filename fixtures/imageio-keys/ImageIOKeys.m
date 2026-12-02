#import "ImageIOKeys.h"
#import <ImageIO/ImageIO.h>
#include <stdio.h>

// G4: the text of ImageIO's exported CFString keys. Apps read frame timing and sizes of GIF and
// APNG images through these constants (CGImageSourceCopyPropertiesAtIndex); each line is
// IK_KEY <symbol>=<text>, in the order below.
#define IK_KEY(key) printf("IK_KEY %s=%s\n", #key, [(__bridge NSString *)(key) UTF8String])

void IKMeasure(void) {
    printf("IK_START\n");
    IK_KEY(kCGImagePropertyGIFDictionary);
    IK_KEY(kCGImagePropertyGIFLoopCount);
    IK_KEY(kCGImagePropertyGIFDelayTime);
    IK_KEY(kCGImagePropertyGIFUnclampedDelayTime);
    IK_KEY(kCGImagePropertyGIFHasGlobalColorMap);
    IK_KEY(kCGImagePropertyGIFImageColorMap);
    IK_KEY(kCGImagePropertyGIFCanvasPixelWidth);
    IK_KEY(kCGImagePropertyGIFCanvasPixelHeight);
    IK_KEY(kCGImagePropertyGIFFrameInfoArray);
    IK_KEY(kCGImagePropertyPNGDictionary);
    IK_KEY(kCGImagePropertyAPNGLoopCount);
    IK_KEY(kCGImagePropertyAPNGDelayTime);
    IK_KEY(kCGImagePropertyAPNGUnclampedDelayTime);
    IK_KEY(kCGImagePropertyAPNGFrameInfoArray);
    IK_KEY(kCGImagePropertyAPNGCanvasPixelWidth);
    IK_KEY(kCGImagePropertyAPNGCanvasPixelHeight);
    IK_KEY(kCGImagePropertyPNGGamma);
    IK_KEY(kCGImagePropertyPNGInterlaceType);
    IK_KEY(kCGImagePropertyPixelWidth);
    IK_KEY(kCGImagePropertyPixelHeight);
    IK_KEY(kCGImagePropertyOrientation);
    IK_KEY(kCGImagePropertyFileSize);
    IK_KEY(kCGImagePropertyHasAlpha);
    IK_KEY(kCGImagePropertyDepth);
    IK_KEY(kCGImagePropertyColorModel);
    IK_KEY(kCGImagePropertyColorModelRGB);
    IK_KEY(kCGImagePropertyDPIWidth);
    IK_KEY(kCGImagePropertyDPIHeight);
    IK_KEY(kCGImagePropertyProfileName);
    IK_KEY(kCGImagePropertyIsFloat);
    IK_KEY(kCGImagePropertyIsIndexed);
    IK_KEY(kCGImagePropertyTIFFDictionary);
    IK_KEY(kCGImagePropertyExifDictionary);
    IK_KEY(kCGImagePropertyJFIFDictionary);
    IK_KEY(kCGImageSourceTypeIdentifierHint);
    IK_KEY(kCGImageSourceShouldCache);
    IK_KEY(kCGImageSourceShouldCacheImmediately);
    IK_KEY(kCGImageSourceShouldAllowFloat);
    IK_KEY(kCGImageSourceCreateThumbnailFromImageIfAbsent);
    IK_KEY(kCGImageSourceCreateThumbnailFromImageAlways);
    IK_KEY(kCGImageSourceThumbnailMaxPixelSize);
    IK_KEY(kCGImageSourceCreateThumbnailWithTransform);
    IK_KEY(kCGImageSourceSubsampleFactor);
    printf("IK_DONE\n");
}
