#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <Photos/Photos.h>

NS_ASSUME_NONNULL_BEGIN

@interface PCFAlbumItem : NSObject

@property (nonatomic, copy, nullable) NSString *localIdentifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) NSUInteger photoCount;

@end

@interface PhotoLibraryManager : NSObject

+ (instancetype)sharedManager;

- (void)requestAuthorizationWithCompletion:(void (^)(BOOL granted))completion;
- (void)fetchAlbumsWithCompletion:(void (^)(NSArray<PCFAlbumItem *> *albums))completion;
- (void)fetchPhotoAssetsForAlbumIdentifier:(nullable NSString *)albumIdentifier
                                   shuffle:(BOOL)shuffle
                                completion:(void (^)(NSArray<PHAsset *> *assets))completion;
- (PHImageRequestID)loadImageForAsset:(PHAsset *)asset
                           targetSize:(CGSize)targetSize
                           completion:(void (^)(UIImage * _Nullable image))completion;
- (void)cancelImageRequest:(PHImageRequestID)requestID;

@end

NS_ASSUME_NONNULL_END
