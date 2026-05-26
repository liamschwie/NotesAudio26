#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>

@interface LPCaptionBarView : UIView
- (void)_layoutCaptionBarForSize:(CGSize)size applyingLayout:(BOOL)apply;
- (void)setPlaybackInformation:(id)info;
- (void)_na26_applyStyling;
- (NSString *)_na26_buildMetadataString;
@end

@interface LPStreamingAudioPlayButtonControl : UIControl
- (void)_na26_applyPillStyling;
- (void)_na26_setPlayingState:(BOOL)playing;
- (void)_na26_showPlaybackButtons;
- (void)_na26_showPlayPill;
- (void)_na26_skipBack;
- (void)_na26_skipForward;
- (void)_na26_togglePlayPause;
@end

@interface LPFlippedView : UIView @end
@interface LPPlayButtonView : UIView @end
@interface LPTextView : UIView @end
@interface ICAudioBarView : UIView @end
@interface LPAudio : NSObject
- (NSURL *)fileURL;
@end
@interface ICAudioController : NSObject
+ (instancetype)sharedAudioController;
- (void)skipAheadByInterval:(double)interval;
- (void)skipBackByInterval:(double)interval;
- (void)togglePlayPause;
@end

static UIColor *kCardBG, *kPillBG, *kPillFG, *kPrimaryText, *kSecondaryText;
static const CGFloat kPillW = 68.0, kPillH = 32.0;
static const NSInteger kPlayLabelTag=0x504C4159, kPlayIconTag=0x49434F4E;
static const NSInteger kSkipBackTag=0x534B4246, kSkipFwdTag=0x534B4657, kCenterBtnTag=0x434E5442;
static const char kLPAudioKey=0, kPlayingStateKey=0, kAssetKey=0;

%ctor {
    kCardBG = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return tc.userInterfaceStyle == UIUserInterfaceStyleDark
            ? [UIColor colorWithRed:38/255.0 green:37/255.0 blue:42/255.0 alpha:1.0]
            : [UIColor colorWithRed:233/255.0 green:233/255.0 blue:235/255.0 alpha:1.0];
    }];
    kPillBG = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return tc.userInterfaceStyle == UIUserInterfaceStyleDark
            ? [UIColor blackColor] : [UIColor whiteColor];
    }];
    kPillFG = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return tc.userInterfaceStyle == UIUserInterfaceStyleDark
            ? [UIColor whiteColor] : [UIColor blackColor];
    }];
    kPrimaryText   = [UIColor labelColor];
    kSecondaryText = [UIColor secondaryLabelColor];
}

static UIView *findDescendantOfClass(UIView *root, Class cls) {
    if ([root isKindOfClass:cls]) return root;
    for (UIView *s in root.subviews) { UIView *f=findDescendantOfClass(s,cls); if(f) return f; }
    return nil;
}
static UIView *findAncestorOfClass(UIView *v, Class cls) {
    UIView *p=v.superview; while(p){if([p isKindOfClass:cls])return p;p=p.superview;} return nil;
}
static void collectLabels(UIView *root, NSMutableArray *out) {
    if ([root isKindOfClass:[UILabel class]] && root.tag != 0x44555241 && root.tag != kPlayLabelTag) [out addObject:root];
    for(UIView *s in root.subviews) collectLabels(s,out);
}

%hook ICAudioBarView
- (void)setHeight:(CGFloat)height { %orig(0); }
- (void)layoutSubviews { %orig; self.hidden=YES; self.alpha=0; }
%end

// Intercept LP's frame assignment for LPPlayButtonView at the source.
// LP always tries to set x=255 during layout — we correct it here.
// UIKit sees old=correct, new=correct → no change → no re-layout → loop broken.
%hook LPPlayButtonView
- (void)setFrame:(CGRect)frame {
    if (self.superview && self.window) {
        UIView *ctrl = findDescendantOfClass(self, NSClassFromString(@"LPStreamingAudioPlayButtonControl"));
        NSNumber *stateNum = ctrl ? objc_getAssociatedObject(ctrl, &kPlayingStateKey) : nil;
        unsigned long long state = stateNum ? stateNum.unsignedLongLongValue : 0;
        CGFloat cardW = self.superview.bounds.size.width;
        if (state == 2 || state == 3) {
            frame.origin.x = cardW - 120.0 - 12.0;
            frame.size.width = 120.0;
        } else {
            frame.origin.x = cardW - frame.size.width - 16.0;
        }
    }
    %orig(frame);
}
%end

%hook LPTextView
- (void)setFrame:(CGRect)frame {
    // Intercept LP's frame assignments before they're stored.
    // On second pass LP tries to set same values → UIKit sees no change → stable.
    if (self.window && [NSStringFromClass(self.superview.class) isEqualToString:@"LPVerticalTextStackView"]) {
        NSArray *sibs = self.superview.subviews;
        // Title (first child): cap to single-line height
        if (sibs.count > 0 && sibs[0] == self && frame.size.height > 18.0) {
            frame.size.height = 17.0;
        }
        // Date (second child): reposition directly after title's actual bottom
        if (sibs.count > 1 && sibs[1] == self) {
            frame.origin.y = CGRectGetMaxY(((UIView *)sibs[0]).frame) + 2.0;
        }
    }
    %orig(frame);
}
- (void)layoutSubviews {
    %orig;
    // Title only: set label properties — no frame changes, no layout loop
    if (!self.window) return;
    if (![NSStringFromClass(self.superview.class) isEqualToString:@"LPVerticalTextStackView"]) return;
    NSArray *sibs = self.superview.subviews;
    if (sibs.count == 0 || sibs[0] != self) return;
    for (UIView *sub in self.subviews) {
        if ([sub isKindOfClass:[UILabel class]]) {
            UILabel *lbl = (UILabel *)sub;
            lbl.numberOfLines = 1;
            lbl.lineBreakMode = NSLineBreakByTruncatingTail;
            break;
        }
    }
}
%end

%hook LPCaptionBarView
- (void)layoutSubviews { %orig; if(self.window)[self _na26_applyStyling]; }
- (void)_buildViewsForCaptionBarIfNeeded { %orig; if(self.window)[self _na26_applyStyling]; }
- (void)_layoutCaptionBarForSize:(CGSize)size applyingLayout:(BOOL)apply { %orig; if(apply&&self.window)[self _na26_applyStyling]; }
- (void)setPlaybackInformation:(id)info {
    %orig;
    id audio=nil; @try{audio=[info valueForKey:@"audio"];}@catch(...){}
    objc_setAssociatedObject(self,&kLPAudioKey,audio,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _na26_applyStyling];
}
%new
- (void)_na26_applyStyling {
    Class cls = NSClassFromString(@"LPStreamingAudioPlayButtonControl");
    if (!cls || !findDescendantOfClass(self, cls)) return;

    UIView *card = findAncestorOfClass(self, NSClassFromString(@"LPFlippedView"));
    if (card) {
        card.backgroundColor = kCardBG;
        card.layer.cornerRadius = 14.0;
        card.layer.cornerCurve = kCACornerCurveContinuous;
        card.clipsToBounds = YES;
        CGRect cf = card.frame;
        if (cf.size.height > 40 && fabs(cf.size.height - 104.0) > 0.5) {
            cf.size.height = 104;
            card.frame = cf;
        }
    }

    // Enforce LPPlayButtonView position — handled by LPPlayButtonView.setFrame: hook

    NSMutableArray *labels = [NSMutableArray array];
    collectLabels(self, labels);

    if (labels.count > 0) {
        UILabel *t = labels[0];
        t.textColor = kPrimaryText;
        t.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        t.numberOfLines = 1;
        t.lineBreakMode = NSLineBreakByTruncatingTail;
        if (t.text.pathExtension.length > 0)
            t.text = t.text.stringByDeletingPathExtension;
    }

    if (labels.count > 1) {
        UILabel *s = labels[1];
        s.textColor = kSecondaryText;
        s.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
        s.numberOfLines = 1;
        s.lineBreakMode = NSLineBreakByTruncatingTail;

        NSString *meta = [self _na26_buildMetadataString];
        NSArray *parts = meta ? [meta componentsSeparatedByString:@"\n"] : nil;
        if (parts.count > 0) {
            s.text = parts[0];
            [s sizeToFit];
        }

        NSInteger kDurTag = 0x44555241;
        UILabel *durLabel = (UILabel *)[self viewWithTag:kDurTag];
        if (!durLabel) {
            durLabel = [[UILabel alloc] init];
            durLabel.tag = kDurTag;
            durLabel.textColor = kSecondaryText;
            durLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
            [self addSubview:durLabel];
        }
        NSString *durStr = (parts.count > 1) ? parts[1] : nil;
        durLabel.hidden = (durStr == nil);
        if (durStr) {
            durLabel.text = durStr;
            [durLabel sizeToFit];
            CGRect dateTVInSelf = [self convertRect:s.superview.frame fromView:s.superview.superview];
            CGRect df = durLabel.frame;
            df.origin = CGPointMake(dateTVInSelf.origin.x, CGRectGetMaxY(dateTVInSelf) + 2);
            df.size.width = 150.0; // wide enough for "MM:SS / MM:SS" always
            durLabel.frame = df;
        }
    }
}
%new
- (NSString *)_na26_buildMetadataString {
    id audio = objc_getAssociatedObject(self, &kLPAudioKey);
    if (!audio) return nil;

    NSString *dateStr = nil;
    NSURL *fileURL = nil;
    @try { fileURL = [(LPAudio*)audio fileURL]; } @catch(...) {}

    if (fileURL && fileURL.isFileURL) {
        NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:fileURL.path error:nil];
        NSDate *d = attrs[NSFileCreationDate] ?: attrs[NSFileModificationDate];
        if (d) {
            static NSDateFormatter *df = nil;
            static dispatch_once_t once;
            dispatch_once(&once, ^{
                df = [[NSDateFormatter alloc] init];
                df.dateFormat = @"MMM d, yyyy 'at' HH:mm";
            });
            dateStr = [df stringFromDate:d];
        }
    }

    AVURLAsset *asset = objc_getAssociatedObject(self, &kAssetKey);
    if (!asset && fileURL && fileURL.isFileURL) {
        asset = [AVURLAsset assetWithURL:fileURL];
        objc_setAssociatedObject(self, &kAssetKey, asset, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!asset) {
        @try { asset = [audio valueForKey:@"_asset"]; } @catch(...) {}
    }

    if (!asset) return dateStr;

    AVKeyValueStatus status = [asset statusOfValueForKey:@"duration" error:nil];
    if (status == AVKeyValueStatusLoaded) {
        Float64 secs = CMTimeGetSeconds(asset.duration);
        if (!isnan(secs) && secs > 0) {
            NSInteger m = (NSInteger)floor(secs / 60.0);
            NSInteger s = (NSInteger)floor(fmod(secs, 60.0));
            NSString *dur = (m > 0)
                ? [NSString stringWithFormat:@"Audio · %ldm", (long)m]
                : [NSString stringWithFormat:@"Audio · %lds", (long)s];
            return dateStr ? [NSString stringWithFormat:@"%@\n%@", dateStr, dur] : dur;
        }
    }

    __weak id ws = self;
    [asset loadValuesAsynchronouslyForKeys:@[@"duration"] completionHandler:^{
        dispatch_async(dispatch_get_main_queue(), ^{ if (ws) [ws _na26_applyStyling]; });
    }];
    return dateStr;
}
%end

%hook LPStreamingAudioPlayButtonControl
- (void)layoutSubviews {
    %orig;
    if (!self.window) return;
    NSNumber *s=objc_getAssociatedObject(self,&kPlayingStateKey);
    unsigned long long state=s?s.unsignedLongLongValue:0;
    if(state==2||state==3)[self _na26_showPlaybackButtons]; else [self _na26_applyPillStyling];
}
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    NSNumber *s=objc_getAssociatedObject(self,&kPlayingStateKey);
    unsigned long long state=s?s.unsignedLongLongValue:0;
    if(state==2||state==3){
        NSInteger tags[]={kSkipBackTag,kCenterBtnTag,kSkipFwdTag};
        for(int i=0;i<3;i++){
            UIView *btn=[self viewWithTag:tags[i]];
            if(!btn||btn.hidden) continue;
            CGPoint local=[btn convertPoint:point fromView:self];
            if([btn pointInside:local withEvent:event]) return btn;
        }
        return nil;
    }
    return %orig;
}
%new
- (void)_na26_applyPillStyling {
    if(!self.superview) return;
    UIView *playBtnView = self.superview;
    if(playBtnView.superview) {
        CGRect pvf = playBtnView.frame;
        CGFloat cardW = playBtnView.superview.bounds.size.width;
        CGFloat targetX = cardW - pvf.size.width - 16;
        if (fabs(pvf.origin.x - targetX) > 0.5) {
            pvf.origin.x = targetX;
            playBtnView.frame = pvf;
        }
    }
    CGRect pb=self.superview.bounds;
    CGRect f=CGRectMake((pb.size.width-kPillW)/2.0,(pb.size.height-kPillH)/2.0,kPillW,kPillH);
    if(!CGRectEqualToRect(f,self.frame)) self.frame=f;
    for(UIView *sub in self.subviews){
        NSInteger t=sub.tag;
        if(t==kSkipBackTag||t==kSkipFwdTag||t==kCenterBtnTag){sub.hidden=YES;continue;}
        if([sub isMemberOfClass:[UIView class]]){
            sub.hidden=NO;sub.frame=self.bounds;
            sub.backgroundColor=kPillBG;
            sub.layer.cornerRadius=kPillH/2.0;
            sub.layer.cornerCurve=kCACornerCurveContinuous;
            sub.clipsToBounds=YES;
        }
        if([sub isKindOfClass:[UIImageView class]]&&t!=kPlayIconTag) sub.hidden=YES;
    }
    for(CALayer *l in self.layer.sublayers){
        if([l isKindOfClass:[CAShapeLayer class]]){
            CAShapeLayer *sl=(CAShapeLayer*)l;
            sl.hidden=YES;sl.opacity=0;sl.strokeColor=nil;sl.fillColor=nil;
        }
    }
    UIImageView *icon=(UIImageView*)[self viewWithTag:kPlayIconTag];
    if(!icon){
        icon=[[UIImageView alloc]init];
        icon.tag=kPlayIconTag;
        icon.contentMode=UIViewContentModeScaleAspectFit;
        icon.tintColor=kPillFG;
        UIImageSymbolConfiguration *cfg=[UIImageSymbolConfiguration configurationWithPointSize:10 weight:UIImageSymbolWeightBold];
        icon.image=[[UIImage systemImageNamed:@"play.fill"]imageByApplyingSymbolConfiguration:cfg];
        [self addSubview:icon];
    }
    icon.hidden=NO; icon.tintColor=kPillFG;
    icon.frame=CGRectMake(15,(kPillH-10)/2.0,10,10);

    UILabel *pl=(UILabel*)[self viewWithTag:kPlayLabelTag];
    if(!pl){
        pl=[[UILabel alloc]init];
        pl.tag=kPlayLabelTag;
        pl.text=@"Play";
        pl.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        pl.userInteractionEnabled=NO;
        [self addSubview:pl];
    }
    pl.hidden=NO; pl.textColor=kPillFG;
    [pl sizeToFit];
    CGRect lf=pl.frame;
    lf.origin=CGPointMake(28,(kPillH-lf.size.height)/2.0);
    pl.frame=lf;
}
%new
- (void)_na26_showPlaybackButtons {
    if(!self.superview) return;

    UIView *playBtnView = self.superview;
    CGFloat expandedW = 120.0;
    if(playBtnView && playBtnView.superview) {
        CGFloat cardW = playBtnView.superview.bounds.size.width;
        CGRect pvf = playBtnView.frame;
        CGFloat targetX = cardW - expandedW - 12.0;
        if (fabs(pvf.origin.x - targetX) > 0.5 || fabs(pvf.size.width - expandedW) > 0.5) {
            pvf.origin.x = targetX;
            pvf.size.width = expandedW;
            playBtnView.frame = pvf;
        }
        playBtnView.backgroundColor = kCardBG;
    }

    CGRect pb = playBtnView.bounds;
    self.frame = pb;
    self.backgroundColor = [UIColor clearColor];

    // Disable LP's gesture recognizers on LPPlayButtonView — they have
    // cancelsTouchesInView=true and cancel our buttons' touchesEnded
    for(UIGestureRecognizer *gr in playBtnView.gestureRecognizers) {
        gr.enabled = NO;
    }

    for(UIView *sub in self.subviews){
        NSInteger t=sub.tag;
        if(t==kSkipBackTag||t==kSkipFwdTag||t==kCenterBtnTag) continue;
        sub.hidden=YES;
    }
    for(CALayer *l in self.layer.sublayers){
        if([l isKindOfClass:[CAShapeLayer class]]){
            CAShapeLayer *sl=(CAShapeLayer*)l;
            sl.hidden=YES;sl.opacity=0;sl.strokeColor=nil;sl.fillColor=nil;
        }
    }

    UIImageSymbolConfiguration *skipCfg=[UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightMedium];
    UIImageSymbolConfiguration *pauseCfg=[UIImageSymbolConfiguration configurationWithPointSize:22 weight:UIImageSymbolWeightMedium];
    CGFloat skipW=28.0, pauseW=22.0;
    CGFloat h=pb.size.height;
    CGFloat gap=22.0; // ← adjust to change spacing between buttons
    CGFloat totalW=skipW+gap+pauseW+gap+skipW;
    CGFloat sideMargin=(pb.size.width-totalW)/2.0;

    UIButton *back=(UIButton*)[self viewWithTag:kSkipBackTag];
    if(!back){
        back=[UIButton buttonWithType:UIButtonTypeSystem];
        back.tag=kSkipBackTag; back.tintColor=kPillFG;
        [back addTarget:self action:@selector(_na26_skipBack) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:back];
    }
    [back setImage:[[UIImage systemImageNamed:@"gobackward.15"]imageByApplyingSymbolConfiguration:skipCfg] forState:UIControlStateNormal];
    back.hidden=NO;
    back.frame=CGRectMake(sideMargin, (h-skipW)/2.0, skipW, skipW);

    UIButton *center=(UIButton*)[self viewWithTag:kCenterBtnTag];
    if(!center){
        center=[UIButton buttonWithType:UIButtonTypeSystem];
        center.tag=kCenterBtnTag; center.tintColor=kPillFG;
        [center addTarget:self action:@selector(_na26_togglePlayPause) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:center];
    }
    NSNumber *so=objc_getAssociatedObject(self,&kPlayingStateKey);
    BOOL playing=so&&so.unsignedLongLongValue==2;
    [center setImage:[[UIImage systemImageNamed:(playing?@"pause.fill":@"play.fill")]imageByApplyingSymbolConfiguration:pauseCfg] forState:UIControlStateNormal];
    center.hidden=NO;
    center.frame=CGRectMake(sideMargin+skipW+gap, (h-pauseW)/2.0, pauseW, pauseW);

    UIButton *fwd=(UIButton*)[self viewWithTag:kSkipFwdTag];
    if(!fwd){
        fwd=[UIButton buttonWithType:UIButtonTypeSystem];
        fwd.tag=kSkipFwdTag; fwd.tintColor=kPillFG;
        [fwd addTarget:self action:@selector(_na26_skipForward) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:fwd];
    }
    [fwd setImage:[[UIImage systemImageNamed:@"goforward.15"]imageByApplyingSymbolConfiguration:skipCfg] forState:UIControlStateNormal];
    fwd.hidden=NO;
    fwd.frame=CGRectMake(sideMargin+skipW+gap+pauseW+gap, (h-skipW)/2.0, skipW, skipW);
}
%new
-(void)_na26_showPlayPill {
    [[self viewWithTag:kSkipBackTag]setHidden:YES];
    [[self viewWithTag:kCenterBtnTag]setHidden:YES];
    [[self viewWithTag:kSkipFwdTag]setHidden:YES];
    UIView *playBtnView = self.superview;
    if(playBtnView && playBtnView.superview) {
        CGFloat cardW = playBtnView.superview.bounds.size.width;
        CGRect pvf = playBtnView.frame;
        pvf.origin.x = cardW - 72.0 - 16.0;
        pvf.size.width = 72.0;
        playBtnView.frame = pvf;
        playBtnView.backgroundColor = [UIColor clearColor];
        // Re-enable LP's gesture recognizers for idle state
        for(UIGestureRecognizer *gr in playBtnView.gestureRecognizers) {
            gr.enabled = YES;
        }
    }
    [self _na26_setPlayingState:NO];
    [self _na26_applyPillStyling];
}
%new
-(void)_na26_setPlayingState:(BOOL)playing {
    UILabel *l=(UILabel*)[self viewWithTag:kPlayLabelTag];
    UIImageView *icon=(UIImageView*)[self viewWithTag:kPlayIconTag];
    UIImageSymbolConfiguration *cfg=[UIImageSymbolConfiguration configurationWithPointSize:10 weight:UIImageSymbolWeightBold];
    if(l)l.text=playing?@"Pause":@"Play";
    if(icon)icon.image=[[UIImage systemImageNamed:(playing?@"pause.fill":@"play.fill")]imageByApplyingSymbolConfiguration:cfg];
}
%new
-(void)_na26_togglePlayPause { [[ICAudioController sharedAudioController] togglePlayPause]; }
%new
-(void)_na26_skipBack { [[ICAudioController sharedAudioController] skipBackByInterval:15.0]; }
%new
-(void)_na26_skipForward { [[ICAudioController sharedAudioController] skipAheadByInterval:15.0]; }

-(void)audioPlayer:(id)player didTransitionToState:(unsigned long long)state {
    %orig;
    objc_setAssociatedObject(self,&kPlayingStateKey,@(state),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if(state==2||state==3){
        [self _na26_setPlayingState:(state==2)];
        [self _na26_showPlaybackButtons];
    } else {
        [self _na26_showPlayPill];
        // Restore "Audio · Xm" when playback stops
        UIView *captionBar = self.superview.superview;
        if (captionBar && [captionBar respondsToSelector:@selector(_na26_applyStyling)])
            [captionBar performSelector:@selector(_na26_applyStyling)];
    }
}

-(void)audioPlayer:(id)player didChangeProgress:(float)progress {
    %orig;
    for(CALayer *l in self.layer.sublayers){
        if([l isKindOfClass:[CAShapeLayer class]]){
            CAShapeLayer *sl=(CAShapeLayer*)l;
            sl.hidden=YES;sl.opacity=0;sl.strokeColor=nil;sl.fillColor=nil;
        }
    }
    if (!self.window) return; // view off-screen, skip update
    UIView *captionBar = self.superview.superview;
    if (!captionBar) return;
    AVURLAsset *asset = objc_getAssociatedObject(captionBar, &kAssetKey);
    if (!asset) return;
    if ([asset statusOfValueForKey:@"duration" error:nil] != AVKeyValueStatusLoaded) return;
    Float64 totalSecs = CMTimeGetSeconds(asset.duration);
    if (isnan(totalSecs) || totalSecs <= 0) return;
    Float64 currentSecs = (Float64)progress * totalSecs;
    NSInteger curM=(NSInteger)floor(currentSecs/60.0), curS=(NSInteger)floor(fmod(currentSecs,60.0));
    NSInteger totM=(NSInteger)floor(totalSecs/60.0), totS=(NSInteger)floor(fmod(totalSecs,60.0));
    UILabel *durLabel = (UILabel *)[captionBar viewWithTag:0x44555241];
    if (!durLabel) return;
    durLabel.hidden = NO;
    // Label is pre-sized to 150pt — no sizeToFit needed, no layout triggered
    durLabel.text = [NSString stringWithFormat:@"%02ld:%02ld / %02ld:%02ld",
                     (long)curM,(long)curS,(long)totM,(long)totS];
}
%end
