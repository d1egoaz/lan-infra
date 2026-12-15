#import <Foundation/Foundation.h>
#import <NetFS/NetFS.h>
int main(void) {
 @autoreleasepool {
 NSURL *url = [NSURL URLWithString:@"smb://diego@linux-mini/linux-mini-srv-data"];
 NSDictionary *options = @{(__bridge NSString *)kNAUIOptionKey:(__bridge NSString *)kNAUIOptionNoUI};
 CFArrayRef paths = NULL;
 int result = NetFSMountURLSync((__bridge CFURLRef)url,NULL,NULL,NULL,(__bridge CFMutableDictionaryRef)[options mutableCopy],NULL,&paths);
 if (paths) CFRelease(paths);
 if (result && result != EEXIST) fprintf(stderr,"NetFS status %d\n",result);
 return result && result != EEXIST;
 }
}
