#import "PhotoLibraryManager.h"

@implementation PCFAlbumItem
@end

@interface PhotoLibraryManager ()
@property (nonatomic, strong) PHImageManager *imageManager;
@end

@implementation PhotoLibraryManager

+ (instancetype)sharedManager {
    static PhotoLibraryManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[PhotoLibraryManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _imageManager = [PHImageManager defaultManager];
    }
    return self;
}

- (PHFetchOptions *)imageFetchOptions {
    PHFetchOptions *options = [[PHFetchOptions alloc] init];
    options.predicate = [NSPredicate predicateWithFormat:@"mediaType = %d", PHAssetMediaTypeImage];
    options.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO]];
    return options;
}

- (void)requestAuthorizationWithCompletion:(void (^)(BOOL granted))completion {
    PHAuthorizationStatus status = [PHPhotoLibrary authorizationStatus];
    if (status == PHAuthorizationStatusAuthorized) {
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(YES);
            });
        }
        return;
    }

    if (status == PHAuthorizationStatusNotDetermined) {
        [PHPhotoLibrary requestAuthorization:^(PHAuthorizationStatus newStatus) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(newStatus == PHAuthorizationStatusAuthorized);
                }
            });
        }];
        return;
    }

    if (completion) {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(NO);
        });
    }
}

- (void)fetchAlbumsWithCompletion:(void (^)(NSArray<PCFAlbumItem *> *albums))completion {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSMutableArray<PCFAlbumItem *> *result = [NSMutableArray array];
        PHFetchOptions *imageOptions = [self imageFetchOptions];

        // 1. All Photos
        PHFetchResult<PHAsset *> *allAssets = [PHAsset fetchAssetsWithMediaType:PHAssetMediaTypeImage options:imageOptions];
        PCFAlbumItem *allItem = [[PCFAlbumItem alloc] init];
        allItem.localIdentifier = nil;
        allItem.title = @"所有照片";
        allItem.photoCount = allAssets.count;
        [result addObject:allItem];

        // 2. Useful Smart Albums
        NSArray<NSNumber *> *smartSubtypes = @[
            @(PHAssetCollectionSubtypeSmartAlbumFavorites),
            @(PHAssetCollectionSubtypeSmartAlbumRecentlyAdded),
            @(PHAssetCollectionSubtypeSmartAlbumSelfPortraits),
            @(PHAssetCollectionSubtypeSmartAlbumScreenshots)
        ];

        NSMutableSet<NSString *> *seenIds = [NSMutableSet set];
        for (NSNumber *subtypeNum in smartSubtypes) {
            PHAssetCollectionSubtype subtype = (PHAssetCollectionSubtype)[subtypeNum integerValue];
            PHFetchResult<PHAssetCollection *> *collections =
                [PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeSmartAlbum
                                                         subtype:subtype
                                                         options:nil];
            [collections enumerateObjectsUsingBlock:^(PHAssetCollection *collection, NSUInteger idx, BOOL *stop) {
                if (!collection.localIdentifier || [seenIds containsObject:collection.localIdentifier]) {
                    return;
                }
                PHFetchResult<PHAsset *> *assets = [PHAsset fetchAssetsInAssetCollection:collection options:imageOptions];
                if (assets.count > 0) {
                    PCFAlbumItem *item = [[PCFAlbumItem alloc] init];
                    item.localIdentifier = collection.localIdentifier;
                    item.title = collection.localizedTitle.length > 0 ? collection.localizedTitle : @"智慧型相簿";
                    item.photoCount = assets.count;
                    [result addObject:item];
                    [seenIds addObject:collection.localIdentifier];
                }
            }];
        }

        // 3. User-created Albums
        PHFetchResult<PHAssetCollection *> *userAlbums =
            [PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeAlbum
                                                     subtype:PHAssetCollectionSubtypeAny
                                                     options:nil];
        [userAlbums enumerateObjectsUsingBlock:^(PHAssetCollection *collection, NSUInteger idx, BOOL *stop) {
            if (!collection.localIdentifier || [seenIds containsObject:collection.localIdentifier]) {
                return;
            }
            PHFetchResult<PHAsset *> *assets = [PHAsset fetchAssetsInAssetCollection:collection options:imageOptions];
            if (assets.count > 0) {
                PCFAlbumItem *item = [[PCFAlbumItem alloc] init];
                item.localIdentifier = collection.localIdentifier;
                item.title = collection.localizedTitle.length > 0 ? collection.localizedTitle : @"未命名相簿";
                item.photoCount = assets.count;
                [result addObject:item];
                [seenIds addObject:collection.localIdentifier];
            }
        }];

        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion([result copy]);
            }
        });
    });
}

- (void)fetchPhotoAssetsForAlbumIdentifier:(NSString *)albumIdentifier
                                   shuffle:(BOOL)shuffle
                                completion:(void (^)(NSArray<PHAsset *> *assets))completion {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        PHFetchOptions *imageOptions = [self imageFetchOptions];
        PHFetchResult<PHAsset *> *fetchResult = nil;

        if (albumIdentifier.length > 0) {
            PHFetchResult<PHAssetCollection *> *collections =
                [PHAssetCollection fetchAssetCollectionsWithLocalIdentifiers:@[albumIdentifier] options:nil];
            PHAssetCollection *collection = collections.firstObject;
            if (collection) {
                fetchResult = [PHAsset fetchAssetsInAssetCollection:collection options:imageOptions];
            }
        }

        if (!fetchResult) {
            fetchResult = [PHAsset fetchAssetsWithMediaType:PHAssetMediaTypeImage options:imageOptions];
        }

        NSMutableArray<PHAsset *> *assets = [NSMutableArray arrayWithCapacity:fetchResult.count];
        [fetchResult enumerateObjectsUsingBlock:^(PHAsset *asset, NSUInteger idx, BOOL *stop) {
            [assets addObject:asset];
        }];

        if (shuffle && assets.count > 1) {
            for (NSUInteger i = assets.count - 1; i > 0; i--) {
                NSUInteger j = arc4random_uniform((uint32_t)(i + 1));
                [assets exchangeObjectAtIndex:i withObjectAtIndex:j];
            }
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion([assets copy]);
            }
        });
    });
}

- (PHImageRequestID)loadImageForAsset:(PHAsset *)asset
                           targetSize:(CGSize)targetSize
                           completion:(void (^)(UIImage * _Nullable image))completion {
    PHImageRequestOptions *options = [[PHImageRequestOptions alloc] init];
    options.deliveryMode = PHImageRequestOptionsDeliveryModeHighQualityFormat;
    options.resizeMode = PHImageRequestOptionsResizeModeFast;
    options.networkAccessAllowed = YES;
    options.synchronous = NO;

    return [self.imageManager requestImageForAsset:asset
                                        targetSize:targetSize
                                       contentMode:PHImageContentModeAspectFit
                                           options:options
                                     resultHandler:^(UIImage * _Nullable result, NSDictionary * _Nullable info) {
        BOOL cancelled = [info[PHImageCancelledKey] boolValue];
        if (cancelled) {
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(result);
            }
        });
    }];
}

- (void)cancelImageRequest:(PHImageRequestID)requestID {
    if (requestID != PHInvalidImageRequestID) {
        [self.imageManager cancelImageRequest:requestID];
    }
}

@end
