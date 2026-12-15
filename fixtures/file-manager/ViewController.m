#import "ViewController.h"
#include <stdarg.h>
#include <stdio.h>

static void FMPrint(NSString *format, ...) {
    va_list args;
    va_start(args, format);
    NSString *line = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    printf("%s\n", line.UTF8String);
    fflush(stdout);
}

static NSString *FMSortedJoin(NSArray<NSString *> *items) {
    if (!items) {
        return @"nil";
    }
    NSArray<NSString *> *sorted = [items sortedArrayUsingSelector:@selector(compare:)];
    return [sorted componentsJoinedByString:@","];
}

static NSString *FMReadText(NSFileManager *fm, NSString *path) {
    NSData *data = [fm contentsAtPath:path];
    if (!data) {
        return @"nil";
    }
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"nil";
}

@interface ViewController ()
@property (nonatomic, strong) UILabel *status;
@property (nonatomic) BOOL ran;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    self.status = [[UILabel alloc] init];
    self.status.accessibilityIdentifier = @"fileManager.status";
    self.status.numberOfLines = 0;
    self.status.text = @"FM_READY";
    self.status.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.status];
    [NSLayoutConstraint activateConstraints:@[
        [self.status.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:20],
        [self.status.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:40],
        [self.status.trailingAnchor constraintLessThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-20],
    ]];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.ran) {
        return;
    }
    self.ran = YES;
    [self runChecks];
    self.status.text = @"FM_DONE";
}

- (void)runChecks {
    NSFileManager *fm = NSFileManager.defaultManager;
    BOOL reset = [NSUserDefaults.standardUserDefaults boolForKey:@"FMReset"];
    FMPrint(@"FM_START reset=%d", reset);

    NSURL *docsURL = [fm URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    NSString *docs = docsURL.path;
    NSString *base = [docs stringByAppendingPathComponent:@"fm-fixture"];
    NSString *persistedPath = [base stringByAppendingPathComponent:@"persisted.txt"];
    NSString *privateDir = [base stringByAppendingPathComponent:@"private-dir"];
    NSString *persistedLink = [base stringByAppendingPathComponent:@"persisted-link"];

    // 1. Inspect persisted state from a previous launch (before any reset/write).
    NSDictionary *beforeFileAttrs = [fm attributesOfItemAtPath:persistedPath error:NULL];
    NSDictionary *beforeDirAttrs = [fm attributesOfItemAtPath:privateDir error:NULL];
    NSDictionary *beforeLinkAttrs = [fm attributesOfItemAtPath:persistedLink error:NULL];
    FMPrint(@"FM_PERSIST_BEFORE file=%@ mode=%lo ctime=%.0f mtime=%.0f dirMode=%lo linkType=%@ linkRead=%@",
            FMReadText(fm, persistedPath),
            (unsigned long)(beforeFileAttrs ? beforeFileAttrs.filePosixPermissions : 0),
            beforeFileAttrs ? beforeFileAttrs.fileCreationDate.timeIntervalSince1970 : 0.0,
            beforeFileAttrs ? beforeFileAttrs.fileModificationDate.timeIntervalSince1970 : 0.0,
            (unsigned long)(beforeDirAttrs ? beforeDirAttrs.filePosixPermissions : 0),
            beforeLinkAttrs ? (beforeLinkAttrs.fileType ?: @"nil") : @"nil",
            FMReadText(fm, persistedLink));

    // Clean work area while ensuring writable directories first.
    if ([fm fileExistsAtPath:base]) {
        [fm setAttributes:@{NSFilePosixPermissions: [NSNumber numberWithInt:0755]} ofItemAtPath:base error:NULL];
        if ([fm fileExistsAtPath:privateDir]) {
            [fm setAttributes:@{NSFilePosixPermissions: [NSNumber numberWithInt:0755]} ofItemAtPath:privateDir error:NULL];
        }
        [fm removeItemAtPath:base error:NULL];
    }

    // 2. Basic directory & path helpers.
    NSURL *tmpURL = fm.temporaryDirectory;
    NSString *cwd = fm.currentDirectoryPath;
    NSString *display = [fm displayNameAtPath:persistedPath];
    NSURL *groupURL = [fm containerURLForSecurityApplicationGroupIdentifier:@"group.org.ipahle.none"];
    FMPrint(@"FM_DIRS docsLast=%@ tmpIsFile=%d cwd=%@ display=%@ groupNil=%d",
            docsURL.lastPathComponent ?: @"nil",
            tmpURL.isFileURL ? 1 : 0,
            cwd ?: @"nil",
            display ?: @"nil",
            groupURL == nil ? 1 : 0);

    // 3. createDirectoryAtPath: and createFileAtPath:contents:attributes: with permissions & dates.
    NSError *err = nil;
    BOOL dirOk = [fm createDirectoryAtPath:privateDir
               withIntermediateDirectories:YES
                                attributes:@{NSFilePosixPermissions: [NSNumber numberWithInt:0700]}
                                     error:&err];
    NSDate *createdDate = [NSDate dateWithTimeIntervalSince1970:1600000000.0];
    NSDate *modifiedDate = [NSDate dateWithTimeIntervalSince1970:1700000000.0];
    NSData *payload = [@"persisted-data" dataUsingEncoding:NSUTF8StringEncoding];
    BOOL fileOk = [fm createFileAtPath:persistedPath
                              contents:payload
                            attributes:@{
                                NSFilePosixPermissions: [NSNumber numberWithInt:0600],
                                NSFileCreationDate: createdDate,
                                NSFileModificationDate: modifiedDate,
                            }];
    NSDictionary *createdAttrs = [fm attributesOfItemAtPath:persistedPath error:&err];
    NSDictionary *privateDirAttrs = [fm attributesOfItemAtPath:privateDir error:&err];
    FMPrint(@"FM_CREATE_ATTRS ok=%d size=%llu type=%@ mode=%lo ctime=%.0f mtime=%.0f dirMode=%lo",
            (dirOk && fileOk) ? 1 : 0,
            createdAttrs.fileSize,
            createdAttrs.fileType ?: @"nil",
            (unsigned long)createdAttrs.filePosixPermissions,
            createdAttrs.fileCreationDate.timeIntervalSince1970,
            createdAttrs.fileModificationDate.timeIntervalSince1970,
            (unsigned long)privateDirAttrs.filePosixPermissions);

    // 4. setAttributes:ofItemAtPath:error: + NSURL resource values + access predicates.
    NSString *workFile = [base stringByAppendingPathComponent:@"work.txt"];
    [fm createFileAtPath:workFile contents:[@"work" dataUsingEncoding:NSUTF8StringEncoding] attributes:nil];
    NSDate *newCtime = [NSDate dateWithTimeIntervalSince1970:1610000000.0];
    NSDate *newMtime = [NSDate dateWithTimeIntervalSince1970:1690000000.0];
    err = nil;
    BOOL setOk = [fm setAttributes:@{
        NSFilePosixPermissions: [NSNumber numberWithInt:0444],
        NSFileCreationDate: newCtime,
        NSFileModificationDate: newMtime,
    } ofItemAtPath:workFile error:&err];
    NSDictionary *pathAttrs = [fm attributesOfItemAtPath:workFile error:&err];
    NSURL *workURL = [NSURL fileURLWithPath:workFile];
    NSNumber *urlReadable = nil;
    NSNumber *urlWritable = nil;
    NSNumber *urlExecutable = nil;
    NSDate *urlMtime = nil;
    [workURL getResourceValue:&urlReadable forKey:@"NSURLIsReadableKey" error:NULL];
    [workURL getResourceValue:&urlWritable forKey:@"NSURLIsWritableKey" error:NULL];
    [workURL getResourceValue:&urlExecutable forKey:@"NSURLIsExecutableKey" error:NULL];
    [workURL getResourceValue:&urlMtime forKey:@"NSURLContentModificationDateKey" error:NULL];
    FMPrint(@"FM_SET_ATTRS ok=%d mode=%lo ctime=%.0f mtime=%.0f urlRead=%d urlWrite=%d urlExec=%d urlMtime=%.0f",
            setOk ? 1 : 0,
            (unsigned long)pathAttrs.filePosixPermissions,
            pathAttrs.fileCreationDate.timeIntervalSince1970,
            pathAttrs.fileModificationDate.timeIntervalSince1970,
            urlReadable.boolValue ? 1 : 0,
            urlWritable.boolValue ? 1 : 0,
            urlExecutable.boolValue ? 1 : 0,
            urlMtime.timeIntervalSince1970);

    int roR = [fm isReadableFileAtPath:workFile] ? 1 : 0;
    int roW = [fm isWritableFileAtPath:workFile] ? 1 : 0;
    int roX = [fm isExecutableFileAtPath:workFile] ? 1 : 0;
    int roD = [fm isDeletableFileAtPath:workFile] ? 1 : 0;

    [fm setAttributes:@{NSFilePosixPermissions: [NSNumber numberWithInt:0755]} ofItemAtPath:workFile error:NULL];
    int exR = [fm isReadableFileAtPath:workFile] ? 1 : 0;
    int exW = [fm isWritableFileAtPath:workFile] ? 1 : 0;
    int exX = [fm isExecutableFileAtPath:workFile] ? 1 : 0;
    int exD = [fm isDeletableFileAtPath:workFile] ? 1 : 0;

    [fm setAttributes:@{NSFilePosixPermissions: [NSNumber numberWithInt:0000]} ofItemAtPath:workFile error:NULL];
    int zR = [fm isReadableFileAtPath:workFile] ? 1 : 0;
    int zW = [fm isWritableFileAtPath:workFile] ? 1 : 0;
    int zX = [fm isExecutableFileAtPath:workFile] ? 1 : 0;
    [fm setAttributes:@{NSFilePosixPermissions: [NSNumber numberWithInt:0644]} ofItemAtPath:workFile error:NULL];

    NSString *missingPath = [base stringByAppendingPathComponent:@"missing.txt"];
    int mR = [fm isReadableFileAtPath:missingPath] ? 1 : 0;
    int mW = [fm isWritableFileAtPath:missingPath] ? 1 : 0;
    int mX = [fm isExecutableFileAtPath:missingPath] ? 1 : 0;
    int mD = [fm isDeletableFileAtPath:missingPath] ? 1 : 0;
    FMPrint(@"FM_ACCESS ro=%d,%d,%d,%d exec=%d,%d,%d,%d zero=%d,%d,%d missing=%d,%d,%d,%d",
            roR, roW, roX, roD, exR, exW, exX, exD, zR, zW, zX, mR, mW, mX, mD);

    // 5. Locked parent directory blocks isDeletableFileAtPath: until restored.
    NSString *lockedDir = [base stringByAppendingPathComponent:@"locked"];
    NSString *lockedChild = [lockedDir stringByAppendingPathComponent:@"child.txt"];
    [fm createDirectoryAtPath:lockedDir withIntermediateDirectories:YES attributes:nil error:NULL];
    [fm createFileAtPath:lockedChild contents:[@"x" dataUsingEncoding:NSUTF8StringEncoding] attributes:nil];
    [fm setAttributes:@{NSFilePosixPermissions: [NSNumber numberWithInt:0555]} ofItemAtPath:lockedDir error:NULL];
    int lockedDel = [fm isDeletableFileAtPath:lockedChild] ? 1 : 0;
    [fm setAttributes:@{NSFilePosixPermissions: [NSNumber numberWithInt:0755]} ofItemAtPath:lockedDir error:NULL];
    int unlockedDel = [fm isDeletableFileAtPath:lockedChild] ? 1 : 0;
    FMPrint(@"FM_LOCKED_DIR lockedDeletable=%d unlockedDeletable=%d", lockedDel, unlockedDel);

    // 6. In-place overwrite preserves creation date while advancing modification date.
    NSString *overFile = [base stringByAppendingPathComponent:@"overwrite.txt"];
    [fm createFileAtPath:overFile
                contents:[@"v1" dataUsingEncoding:NSUTF8StringEncoding]
              attributes:@{
                  NSFileCreationDate: [NSDate dateWithTimeIntervalSince1970:1600000000.0],
                  NSFileModificationDate: [NSDate dateWithTimeIntervalSince1970:1650000000.0],
              }];
    [[@"v2-updated" dataUsingEncoding:NSUTF8StringEncoding] writeToFile:overFile atomically:NO];
    NSDictionary *afterOver = [fm attributesOfItemAtPath:overFile error:NULL];
    int ctimeKept = (afterOver.fileCreationDate.timeIntervalSince1970 == 1600000000.0) ? 1 : 0;
    int mtimeAdvanced = (afterOver.fileModificationDate.timeIntervalSince1970 > 1650000000.0) ? 1 : 0;
    FMPrint(@"FM_OVERWRITE ctimeKept=%d mtimeAdvanced=%d", ctimeKept, mtimeAdvanced);

    // 7. Missing-path error handling.
    NSError *missingErr = nil;
    BOOL missingSetOk = [fm setAttributes:@{NSFilePosixPermissions: [NSNumber numberWithInt:0644]}
                             ofItemAtPath:missingPath
                                    error:&missingErr];
    NSError *missingAttrErr = nil;
    NSDictionary *missingAttrs = [fm attributesOfItemAtPath:missingPath error:&missingAttrErr];
    FMPrint(@"FM_ERRORS setOk=%d setErr=%d attrNil=%d attrErr=%d",
            missingSetOk ? 1 : 0,
            missingErr != nil ? 1 : 0,
            missingAttrs == nil ? 1 : 0,
            missingAttrErr != nil ? 1 : 0);

    // 8. Symlink creation, destination, read-through, and non-following attributes.
    err = nil;
    BOOL linkOk = [fm createSymbolicLinkAtPath:persistedLink withDestinationPath:persistedPath error:&err];
    NSString *dest = [fm destinationOfSymbolicLinkAtPath:persistedLink error:&err];
    NSDictionary *linkAttrs = [fm attributesOfItemAtPath:persistedLink error:&err];
    NSDictionary *targetAttrs = [fm attributesOfItemAtPath:persistedPath error:&err];
    FMPrint(@"FM_SYMLINK created=%d destLast=%@ read=%@ linkType=%@ targetType=%@",
            linkOk ? 1 : 0,
            dest.lastPathComponent ?: @"nil",
            FMReadText(fm, persistedLink),
            linkAttrs.fileType ?: @"nil",
            targetAttrs.fileType ?: @"nil");

    // 9. subpaths, enumeratorAtPath:, and contentsOfDirectoryAtURL:.
    NSString *tree = [base stringByAppendingPathComponent:@"tree"];
    NSString *treeSub = [tree stringByAppendingPathComponent:@"sub"];
    [fm createDirectoryAtPath:treeSub withIntermediateDirectories:YES attributes:nil error:NULL];
    [fm createFileAtPath:[tree stringByAppendingPathComponent:@"alpha.txt"]
                contents:[@"same" dataUsingEncoding:NSUTF8StringEncoding]
              attributes:nil];
    [fm createFileAtPath:[treeSub stringByAppendingPathComponent:@"beta.txt"]
                contents:[@"same" dataUsingEncoding:NSUTF8StringEncoding]
              attributes:nil];
    NSArray<NSString *> *sub1 = [fm subpathsOfDirectoryAtPath:tree error:NULL];
    NSArray<NSString *> *sub2 = [fm subpathsAtPath:tree];
    NSDirectoryEnumerator *en = [fm enumeratorAtPath:tree];
    NSString *firstObj = [en nextObject];
    NSArray *restObjs = [en allObjects];
    NSArray<NSURL *> *dirURLs = [fm contentsOfDirectoryAtURL:[NSURL fileURLWithPath:tree]
                                  includingPropertiesForKeys:nil
                                                     options:0
                                                       error:NULL];
    NSMutableArray<NSString *> *urlNames = [NSMutableArray array];
    for (NSURL *item in dirURLs) {
        if (item.isFileURL && item.lastPathComponent) {
            [urlNames addObject:item.lastPathComponent];
        }
    }
    FMPrint(@"FM_ENUM subpaths=%@ subpathsAt=%@ enumFirst=%d enumTotal=%lu dirUrls=%@",
            FMSortedJoin(sub1),
            FMSortedJoin(sub2),
            firstObj != nil ? 1 : 0,
            (unsigned long)((firstObj ? 1 : 0) + restObjs.count),
            FMSortedJoin(urlNames));

    // 10. contentsEqualAtPath:andPath: for files and directories.
    NSString *treeCopy = [base stringByAppendingPathComponent:@"tree-copy"];
    NSString *treeCopySub = [treeCopy stringByAppendingPathComponent:@"sub"];
    [fm createDirectoryAtPath:treeCopySub withIntermediateDirectories:YES attributes:nil error:NULL];
    [fm createFileAtPath:[treeCopy stringByAppendingPathComponent:@"alpha.txt"]
                contents:[@"same" dataUsingEncoding:NSUTF8StringEncoding]
              attributes:nil];
    [fm createFileAtPath:[treeCopySub stringByAppendingPathComponent:@"beta.txt"]
                contents:[@"same" dataUsingEncoding:NSUTF8StringEncoding]
              attributes:nil];
    NSString *diffFile = [base stringByAppendingPathComponent:@"diff.txt"];
    [fm createFileAtPath:diffFile contents:[@"other" dataUsingEncoding:NSUTF8StringEncoding] attributes:nil];
    int sameFile = [fm contentsEqualAtPath:[tree stringByAppendingPathComponent:@"alpha.txt"]
                                   andPath:[treeSub stringByAppendingPathComponent:@"beta.txt"]] ? 1 : 0;
    int diffF = [fm contentsEqualAtPath:[tree stringByAppendingPathComponent:@"alpha.txt"]
                                andPath:diffFile] ? 1 : 0;
    int sameDir = [fm contentsEqualAtPath:tree andPath:treeCopy] ? 1 : 0;
    [fm createFileAtPath:[treeCopy stringByAppendingPathComponent:@"extra.txt"]
                contents:[@"x" dataUsingEncoding:NSUTF8StringEncoding]
              attributes:nil];
    int diffDir = [fm contentsEqualAtPath:tree andPath:treeCopy] ? 1 : 0;
    FMPrint(@"FM_EQUAL sameFile=%d diffFile=%d sameDir=%d diffDir=%d", sameFile, diffF, sameDir, diffDir);

    // 11. copyItemAtPath: and moveItemAtPath: preserve permissions and dates.
    NSString *srcPath = [base stringByAppendingPathComponent:@"src.txt"];
    NSString *copyPath = [base stringByAppendingPathComponent:@"copy.txt"];
    NSString *movePath = [base stringByAppendingPathComponent:@"moved.txt"];
    [fm createFileAtPath:srcPath
                contents:[@"cm" dataUsingEncoding:NSUTF8StringEncoding]
              attributes:@{
                  NSFilePosixPermissions: [NSNumber numberWithInt:0600],
                  NSFileCreationDate: [NSDate dateWithTimeIntervalSince1970:1620000000.0],
                  NSFileModificationDate: [NSDate dateWithTimeIntervalSince1970:1680000000.0],
              }];
    BOOL copyOk = [fm copyItemAtPath:srcPath toPath:copyPath error:NULL];
    NSDictionary *copyAttrs = [fm attributesOfItemAtPath:copyPath error:NULL];
    BOOL moveOk = [fm moveItemAtPath:srcPath toPath:movePath error:NULL];
    NSDictionary *moveAttrs = [fm attributesOfItemAtPath:movePath error:NULL];
    FMPrint(@"FM_COPY_MOVE copyOk=%d copyMode=%lo copyMtime=%.0f moveOk=%d moveMode=%lo moveCtime=%.0f moveMtime=%.0f oldExists=%d",
            copyOk ? 1 : 0,
            (unsigned long)copyAttrs.filePosixPermissions,
            copyAttrs.fileModificationDate.timeIntervalSince1970,
            moveOk ? 1 : 0,
            (unsigned long)moveAttrs.filePosixPermissions,
            moveAttrs.fileCreationDate.timeIntervalSince1970,
            moveAttrs.fileModificationDate.timeIntervalSince1970,
            [fm fileExistsAtPath:srcPath] ? 1 : 0);

    // Ensure persisted.txt / private-dir / persisted-link stay intact for the restart launch.
    FMPrint(@"FM_DONE");
}

@end
