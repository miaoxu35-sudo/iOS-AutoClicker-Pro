//
//  main.m
//  SimpleAutoClicker Host App (.ipa)
//
//  Standalone iOS 14+ host application embedding SimpleAutoClicker.dylib.
//  Provides:
//    Tab 1: Built-in WKWebView Browser for web auto-clicking
//    Tab 2: Multi-Touch, Swipe & Jitter Playground with real-time CPS meter
//

#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <QuartzCore/QuartzCore.h>
#import <dlfcn.h>

#pragma mark - Tab 1: Built-in Web Browser

@interface ACBrowserViewController : UIViewController <UITextFieldDelegate, WKNavigationDelegate>
@property (nonatomic, strong) UITextField *urlField;
@property (nonatomic, strong) UIButton *backBtn;
@property (nonatomic, strong) UIButton *forwardBtn;
@property (nonatomic, strong) UIButton *desktopBtn;
@property (nonatomic, strong) UIProgressView *progressView;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, assign) BOOL desktopMode;
@end

@implementation ACBrowserViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.08 green:0.09 blue:0.12 alpha:1.0];

    UIView *topBar = [[UIView alloc] init];
    topBar.backgroundColor = [UIColor colorWithRed:0.12 green:0.13 blue:0.17 alpha:1.0];
    topBar.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:topBar];

    self.backBtn = [self makeNavBtn:@"◀" action:@selector(goBack)];
    self.forwardBtn = [self makeNavBtn:@"▶" action:@selector(goForward)];
    UIButton *reloadBtn = [self makeNavBtn:@"↻" action:@selector(reloadPage)];
    UIButton *homeBtn = [self makeNavBtn:@"⌂" action:@selector(loadHomePage)];
    self.desktopBtn = [self makeNavBtn:@"📱" action:@selector(toggleDesktopUA)];

    self.urlField = [[UITextField alloc] init];
    self.urlField.translatesAutoresizingMaskIntoConstraints = NO;
    self.urlField.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.10];
    self.urlField.textColor = [UIColor whiteColor];
    self.urlField.font = [UIFont systemFontOfSize:13.5];
    self.urlField.layer.cornerRadius = 8.0;
    self.urlField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.urlField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.urlField.keyboardType = UIKeyboardTypeURL;
    self.urlField.returnKeyType = UIReturnKeyGo;
    self.urlField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.urlField.attributedPlaceholder = [[NSAttributedString alloc]
        initWithString:@"输入网址或关键词..."
            attributes:@{NSForegroundColorAttributeName: [[UIColor whiteColor] colorWithAlphaComponent:0.45]}];
    UIView *leftPad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 1)];
    self.urlField.leftView = leftPad;
    self.urlField.leftViewMode = UITextFieldViewModeAlways;
    self.urlField.delegate = self;

    UIStackView *barStack = [[UIStackView alloc] initWithArrangedSubviews:@[
        self.backBtn, self.forwardBtn, self.urlField, reloadBtn, self.desktopBtn, homeBtn
    ]];
    barStack.axis = UILayoutConstraintAxisHorizontal;
    barStack.spacing = 6.0;
    barStack.alignment = UIStackViewAlignmentCenter;
    barStack.translatesAutoresizingMaskIntoConstraints = NO;
    [topBar addSubview:barStack];

    self.progressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleBar];
    self.progressView.translatesAutoresizingMaskIntoConstraints = NO;
    self.progressView.progressTintColor = [UIColor colorWithRed:0.0 green:0.78 blue:1.0 alpha:1.0];
    self.progressView.trackTintColor = [UIColor clearColor];
    self.progressView.hidden = YES;
    [self.view addSubview:self.progressView];

    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    cfg.allowsInlineMediaPlayback = YES;
    self.webView = [[WKWebView alloc] initWithFrame:CGRectZero configuration:cfg];
    self.webView.translatesAutoresizingMaskIntoConstraints = NO;
    self.webView.navigationDelegate = self;
    self.webView.allowsBackForwardNavigationGestures = YES;
    self.webView.backgroundColor = [UIColor colorWithRed:0.08 green:0.09 blue:0.12 alpha:1.0];
    [self.view addSubview:self.webView];

    [self.webView addObserver:self forKeyPath:@"estimatedProgress" options:NSKeyValueObservingOptionNew context:NULL];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [topBar.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [topBar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [topBar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [topBar.bottomAnchor constraintEqualToAnchor:safe.topAnchor constant:48],

        [barStack.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:8],
        [barStack.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-8],
        [barStack.bottomAnchor constraintEqualToAnchor:topBar.bottomAnchor constant:-6],
        [barStack.heightAnchor constraintEqualToConstant:36],

        [self.urlField.heightAnchor constraintEqualToConstant:34],

        [self.progressView.topAnchor constraintEqualToAnchor:topBar.bottomAnchor],
        [self.progressView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.progressView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.progressView.heightAnchor constraintEqualToConstant:2.5],

        [self.webView.topAnchor constraintEqualToAnchor:topBar.bottomAnchor],
        [self.webView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.webView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.webView.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
    ]];

    [self loadHomePage];
}

- (void)dealloc {
    @try {
        [self.webView removeObserver:self forKeyPath:@"estimatedProgress"];
    } @catch (NSException *ignored) {}
}

- (UIButton *)makeNavBtn:(NSString *)title action:(SEL)action {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    [btn setTitle:title forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    btn.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [btn.widthAnchor constraintEqualToConstant:30],
        [btn.heightAnchor constraintEqualToConstant:34],
    ]];
    [btn addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

- (void)loadHomePage {
    self.urlField.text = @"";
    NSString *html =
    @"<!DOCTYPE html><html lang='zh-CN'><head>"
     "<meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no'>"
     "<style>"
     "body{margin:0;padding:24px 18px;font-family:-apple-system,BlinkMacSystemFont,sans-serif;background:#12151c;color:#f1f5f9;}"
     "h1{font-size:22px;margin:0 0 6px;color:#38bdf8;}"
     "p.sub{color:#94a3b8;font-size:13px;margin:0 0 18px;}"
     ".card{background:#1c212e;border:1px solid rgba(255,255,255,0.08);border-radius:14px;padding:16px;margin-bottom:14px;}"
     ".card h2{font-size:15px;margin:0 0 10px;color:#fff;}"
     ".card ol{margin:0;padding-left:18px;color:#cbd5e1;font-size:13.5px;line-height:1.7;}"
     ".grid{display:grid;grid-template-columns:1fr 1fr;gap:10px;margin-top:10px;}"
     "a.link{display:block;text-align:center;padding:11px 8px;border-radius:10px;background:#263044;color:#e2e8f0;text-decoration:none;font-size:13.5px;font-weight:600;}"
     ".demo-btn{width:100%;padding:16px;border:none;border-radius:12px;background:linear-gradient(135deg,#0284c7,#2563eb);color:#fff;font-size:16px;font-weight:700;cursor:pointer;margin-top:8px;}"
     ".demo-btn:active{transform:scale(0.98);}"
     "#cnt{font-size:28px;font-weight:800;color:#34d399;text-align:center;margin:8px 0 4px;}"
     "</style></head><body>"
     "<h1>⚡ 连点器 Pro · 网页模式</h1>"
     "<p class='sub'>已自动加载 SimpleAutoClicker.dylib 引擎，点击右侧悬浮条即可开始。</p>"
     "<div class='card'><h2>快速体验（直接点下方按钮测试网页连点）</h2>"
     "<div id='cnt'>0</div>"
     "<button class='demo-btn' onclick=\"window.__c=(window.__c||0)+1;document.getElementById('cnt').innerText=window.__c;\">点我测试网页连点</button>"
     "</div>"
     "<div class='card'><h2>使用步骤</h2><ol>"
     "<li>在顶部地址栏输入目标网址（抢购、H5 小游戏、网页打卡等）。</li>"
     "<li>点击右侧悬浮条的 <b>⊕</b> 添加点击准星，或 <b>↗</b> 添加滑动手势，直接拖到目标位置。</li>"
     "<li>点击 <b>⚙</b> 可设置频率、随机抖动防检测、多套方案保存与定时停止。</li>"
     "<li>点击 <b>▶</b> 启动连点；底部切换到「连点测试」可可视化查看多指与偏移落点。</li>"
     "</ol></div>"
     "<div class='card'><h2>快捷入口</h2><div class='grid'>"
     "<a class='link' href='https://www.baidu.com'>百度</a>"
     "<a class='link' href='https://www.bing.com'>必应</a>"
     "<a class='link' href='https://cpstest.org/'>CPS 测速站</a>"
     "<a class='link' href='https://github.com'>GitHub</a>"
     "</div></div></body></html>";
    [self.webView loadHTMLString:html baseURL:nil];
}

- (void)navigateToInput:(NSString *)raw {
    NSString *trimmed = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) return;

    NSString *urlStr = trimmed;
    if (![urlStr hasPrefix:@"http://"] && ![urlStr hasPrefix:@"https://"]) {
        if ([urlStr containsString:@"."] && ![urlStr containsString:@" "]) {
            urlStr = [@"https://" stringByAppendingString:urlStr];
        } else {
            NSString *q = [urlStr stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
            urlStr = [NSString stringWithFormat:@"https://www.bing.com/search?q=%@", q ?: @""];
        }
    }
    NSURL *url = [NSURL URLWithString:urlStr];
    if (url) {
        [self.webView loadRequest:[NSURLRequest requestWithURL:url]];
    }
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self navigateToInput:textField.text];
    return YES;
}

- (void)goBack {
    if (self.webView.canGoBack) [self.webView goBack];
}

- (void)goForward {
    if (self.webView.canGoForward) [self.webView goForward];
}

- (void)reloadPage {
    if (self.webView.URL && ![self.webView.URL.absoluteString isEqualToString:@"about:blank"]) {
        [self.webView reload];
    } else {
        [self loadHomePage];
    }
}

- (void)toggleDesktopUA {
    self.desktopMode = !self.desktopMode;
    [self.desktopBtn setTitle:self.desktopMode ? @"💻" : @"📱" forState:UIControlStateNormal];
    self.webView.customUserAgent = self.desktopMode
        ? @"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
        : nil;
    [self reloadPage];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if ([keyPath isEqualToString:@"estimatedProgress"]) {
        float p = (float)self.webView.estimatedProgress;
        self.progressView.hidden = (p >= 1.0 || p <= 0.0);
        [self.progressView setProgress:p animated:YES];
    }
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    NSString *abs = webView.URL.absoluteString;
    if (abs.length > 0 && ![abs isEqualToString:@"about:blank"]) {
        self.urlField.text = abs;
    }
    self.backBtn.alpha = webView.canGoBack ? 1.0 : 0.35;
    self.forwardBtn.alpha = webView.canGoForward ? 1.0 : 0.35;
}

@end

#pragma mark - Tab 2: Touch, Swipe & Jitter Playground

@interface ACTouchCanvasView : UIView
@property (nonatomic, copy) void (^onTapRecorded)(CGPoint pt);
@property (nonatomic, copy) void (^onSwipeRecorded)(void);
- (void)clearTrails;
@end

@interface ACTouchCanvasView ()
@property (nonatomic, strong) NSMutableArray<NSValue *> *recentDots;
@property (nonatomic, strong) NSMutableArray<UIBezierPath *> *recentSwipes;
@property (nonatomic, strong) NSMapTable<UITouch *, UIBezierPath *> *activeSwipePaths;
@property (nonatomic, strong) NSMapTable<UITouch *, NSValue *> *touchStartPoints;
@end

@implementation ACTouchCanvasView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.multipleTouchEnabled = YES;
        self.backgroundColor = [UIColor colorWithRed:0.10 green:0.12 blue:0.16 alpha:1.0];
        self.layer.cornerRadius = 14.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12].CGColor;
        _recentDots = [NSMutableArray array];
        _recentSwipes = [NSMutableArray array];
        _activeSwipePaths = [NSMapTable strongToStrongObjectsMapTable];
        _touchStartPoints = [NSMapTable strongToStrongObjectsMapTable];
    }
    return self;
}

- (void)clearTrails {
    [self.recentDots removeAllObjects];
    [self.recentSwipes removeAllObjects];
    [self.activeSwipePaths removeAllObjects];
    [self.touchStartPoints removeAllObjects];
    [self setNeedsDisplay];
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UITouch *t in touches) {
        CGPoint p = [t locationInView:self];
        [self.touchStartPoints setObject:[NSValue valueWithCGPoint:p] forKey:t];
        UIBezierPath *path = [UIBezierPath bezierPath];
        [path moveToPoint:p];
        [self.activeSwipePaths setObject:path forKey:t];
    }
    [self setNeedsDisplay];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UITouch *t in touches) {
        CGPoint p = [t locationInView:self];
        UIBezierPath *path = [self.activeSwipePaths objectForKey:t];
        [path addLineToPoint:p];
    }
    [self setNeedsDisplay];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UITouch *t in touches) {
        CGPoint endPt = [t locationInView:self];
        NSValue *startVal = [self.touchStartPoints objectForKey:t];
        UIBezierPath *path = [self.activeSwipePaths objectForKey:t];
        [self.touchStartPoints removeObjectForKey:t];
        [self.activeSwipePaths removeObjectForKey:t];

        CGPoint startPt = startVal ? [startVal CGPointValue] : endPt;
        CGFloat dist = hypot(endPt.x - startPt.x, endPt.y - startPt.y);

        if (dist > 18.0 && path) {
            [path addLineToPoint:endPt];
            [self.recentSwipes addObject:path];
            if (self.recentSwipes.count > 20) [self.recentSwipes removeObjectAtIndex:0];
            if (self.onSwipeRecorded) self.onSwipeRecorded();
        } else {
            [self.recentDots addObject:[NSValue valueWithCGPoint:endPt]];
            if (self.recentDots.count > 120) [self.recentDots removeObjectAtIndex:0];
            if (self.onTapRecorded) self.onTapRecorded(endPt);
        }
    }
    [self setNeedsDisplay];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UITouch *t in touches) {
        [self.touchStartPoints removeObjectForKey:t];
        [self.activeSwipePaths removeObjectForKey:t];
    }
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    // Subtle grid
    [[[UIColor whiteColor] colorWithAlphaComponent:0.04] setStroke];
    UIBezierPath *grid = [UIBezierPath bezierPath];
    grid.lineWidth = 1.0;
    for (CGFloat x = 32; x < rect.size.width; x += 32) {
        [grid moveToPoint:CGPointMake(x, 0)];
        [grid addLineToPoint:CGPointMake(x, rect.size.height)];
    }
    for (CGFloat y = 32; y < rect.size.height; y += 32) {
        [grid moveToPoint:CGPointMake(0, y)];
        [grid addLineToPoint:CGPointMake(rect.size.width, y)];
    }
    [grid stroke];

    // Historical swipes
    for (NSUInteger i = 0; i < self.recentSwipes.count; i++) {
        CGFloat alpha = 0.25 + 0.7 * ((CGFloat)(i + 1) / (CGFloat)self.recentSwipes.count);
        [[UIColor colorWithRed:1.0 green:0.62 blue:0.04 alpha:alpha] setStroke];
        UIBezierPath *p = self.recentSwipes[i];
        p.lineWidth = 2.5;
        p.lineCapStyle = kCGLineCapRound;
        [p stroke];
    }

    // Active in-progress swipes
    [[UIColor colorWithRed:0.19 green:0.85 blue:0.45 alpha:0.95] setStroke];
    for (UIBezierPath *p in [self.activeSwipePaths objectEnumerator]) {
        p.lineWidth = 3.0;
        p.lineCapStyle = kCGLineCapRound;
        [p stroke];
    }

    // Historical tap scatter dots (visualizes anti-detect coordinate jitter!)
    for (NSUInteger i = 0; i < self.recentDots.count; i++) {
        CGPoint pt = [self.recentDots[i] CGPointValue];
        CGFloat alpha = 0.2 + 0.8 * ((CGFloat)(i + 1) / (CGFloat)self.recentDots.count);
        [[UIColor colorWithRed:0.0 green:0.78 blue:1.0 alpha:alpha] setFill];
        CGRect dotRect = CGRectMake(pt.x - 4, pt.y - 4, 8, 8);
        CGContextFillEllipseInRect(ctx, dotRect);
    }
}

@end

@interface ACPlaygroundViewController : UIViewController
@property (nonatomic, strong) UILabel *statsLabel;
@property (nonatomic, strong) NSMutableArray<UIButton *> *zoneButtons;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *zoneCounts;
@property (nonatomic, strong) ACTouchCanvasView *canvasView;
@property (nonatomic, assign) NSInteger totalTaps;
@property (nonatomic, assign) NSInteger totalSwipes;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *recentTapTimestamps;
@property (nonatomic, strong) NSTimer *cpsTimer;
@end

@implementation ACPlaygroundViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.08 green:0.09 blue:0.12 alpha:1.0];
    self.zoneButtons = [NSMutableArray array];
    self.zoneCounts = [NSMutableArray arrayWithObjects:@0, @0, @0, @0, nil];
    self.recentTapTimestamps = [NSMutableArray array];

    UILabel *titleLbl = [[UILabel alloc] init];
    titleLbl.text = @"🎯 连点 / 多指 / 滑动 / 抖动测试台";
    titleLbl.font = [UIFont boldSystemFontOfSize:17];
    titleLbl.textColor = [UIColor whiteColor];
    titleLbl.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:titleLbl];

    UIButton *resetBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [resetBtn setTitle:@"重置" forState:UIControlStateNormal];
    [resetBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    resetBtn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
    resetBtn.layer.cornerRadius = 8.0;
    resetBtn.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    resetBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [resetBtn addTarget:self action:@selector(resetStats) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:resetBtn];

    self.statsLabel = [[UILabel alloc] init];
    self.statsLabel.font = [UIFont monospacedDigitSystemFontOfSize:13.5 weight:UIFontWeightSemibold];
    self.statsLabel.textColor = [UIColor colorWithRed:0.25 green:0.86 blue:0.55 alpha:1.0];
    self.statsLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.statsLabel];

    UIStackView *zonesRow = [[UIStackView alloc] init];
    zonesRow.axis = UILayoutConstraintAxisHorizontal;
    zonesRow.spacing = 8.0;
    zonesRow.distribution = UIStackViewDistributionFillEqually;
    zonesRow.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:zonesRow];

    NSArray<NSString *> *names = @[@"区域 A", @"区域 B", @"区域 C", @"区域 D"];
    NSArray<UIColor *> *colors = @[
        [UIColor colorWithRed:0.06 green:0.45 blue:0.78 alpha:0.9],
        [UIColor colorWithRed:0.46 green:0.28 blue:0.82 alpha:0.9],
        [UIColor colorWithRed:0.82 green:0.44 blue:0.08 alpha:0.9],
        [UIColor colorWithRed:0.12 green:0.62 blue:0.38 alpha:0.9],
    ];
    for (NSInteger i = 0; i < 4; i++) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.tag = i;
        btn.backgroundColor = colors[i];
        btn.layer.cornerRadius = 12.0;
        btn.titleLabel.numberOfLines = 2;
        btn.titleLabel.textAlignment = NSTextAlignmentCenter;
        btn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
        [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        [btn setTitle:[NSString stringWithFormat:@"%@\n0", names[i]] forState:UIControlStateNormal];
        [btn addTarget:self action:@selector(zoneTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.zoneButtons addObject:btn];
        [zonesRow addArrangedSubview:btn];
    }

    UILabel *canvasHint = [[UILabel alloc] init];
    canvasHint.text = @"下方触控画板可实时观察「点击落点随机偏移」与「贝塞尔滑动轨迹」";
    canvasHint.font = [UIFont systemFontOfSize:12];
    canvasHint.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.6];
    canvasHint.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:canvasHint];

    self.canvasView = [[ACTouchCanvasView alloc] initWithFrame:CGRectZero];
    self.canvasView.translatesAutoresizingMaskIntoConstraints = NO;
    __weak typeof(self) weakSelf = self;
    self.canvasView.onTapRecorded = ^(CGPoint pt) {
        [weakSelf recordTap];
    };
    self.canvasView.onSwipeRecorded = ^{
        weakSelf.totalSwipes += 1;
        [weakSelf refreshStatsText];
    };
    [self.view addSubview:self.canvasView];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [titleLbl.topAnchor constraintEqualToAnchor:safe.topAnchor constant:12],
        [titleLbl.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:14],

        [resetBtn.centerYAnchor constraintEqualToAnchor:titleLbl.centerYAnchor],
        [resetBtn.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],
        [resetBtn.widthAnchor constraintEqualToConstant:56],
        [resetBtn.heightAnchor constraintEqualToConstant:30],

        [self.statsLabel.topAnchor constraintEqualToAnchor:titleLbl.bottomAnchor constant:8],
        [self.statsLabel.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:14],
        [self.statsLabel.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],

        [zonesRow.topAnchor constraintEqualToAnchor:self.statsLabel.bottomAnchor constant:12],
        [zonesRow.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:14],
        [zonesRow.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],
        [zonesRow.heightAnchor constraintEqualToConstant:78],

        [canvasHint.topAnchor constraintEqualToAnchor:zonesRow.bottomAnchor constant:12],
        [canvasHint.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:14],
        [canvasHint.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],

        [self.canvasView.topAnchor constraintEqualToAnchor:canvasHint.bottomAnchor constant:8],
        [self.canvasView.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:14],
        [self.canvasView.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],
        [self.canvasView.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-12],
    ]];

    [self refreshStatsText];
    self.cpsTimer = [NSTimer scheduledTimerWithTimeInterval:0.25 target:self selector:@selector(refreshStatsText) userInfo:nil repeats:YES];
}

- (void)dealloc {
    [self.cpsTimer invalidate];
}

- (void)recordTap {
    self.totalTaps += 1;
    [self.recentTapTimestamps addObject:@(CACurrentMediaTime())];
    [self refreshStatsText];
}

- (void)zoneTapped:(UIButton *)btn {
    NSInteger idx = btn.tag;
    NSInteger c = [self.zoneCounts[idx] integerValue] + 1;
    self.zoneCounts[idx] = @(c);
    NSArray<NSString *> *names = @[@"区域 A", @"区域 B", @"区域 C", @"区域 D"];
    [btn setTitle:[NSString stringWithFormat:@"%@\n%ld", names[idx], (long)c] forState:UIControlStateNormal];

    [UIView animateWithDuration:0.06 animations:^{
        btn.transform = CGAffineTransformMakeScale(0.94, 0.94);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.08 animations:^{
            btn.transform = CGAffineTransformIdentity;
        }];
    }];
    [self recordTap];
}

- (void)refreshStatsText {
    CFTimeInterval now = CACurrentMediaTime();
    while (self.recentTapTimestamps.count > 0 && (now - [self.recentTapTimestamps.firstObject doubleValue]) > 1.0) {
        [self.recentTapTimestamps removeObjectAtIndex:0];
    }
    NSInteger cps = (NSInteger)self.recentTapTimestamps.count;
    self.statsLabel.text = [NSString stringWithFormat:@"总点击: %ld  |  实时频率: %ld 次/秒  |  滑动: %ld",
                            (long)self.totalTaps, (long)cps, (long)self.totalSwipes];
}

- (void)resetStats {
    self.totalTaps = 0;
    self.totalSwipes = 0;
    [self.recentTapTimestamps removeAllObjects];
    NSArray<NSString *> *names = @[@"区域 A", @"区域 B", @"区域 C", @"区域 D"];
    for (NSInteger i = 0; i < 4; i++) {
        self.zoneCounts[i] = @0;
        [self.zoneButtons[i] setTitle:[NSString stringWithFormat:@"%@\n0", names[i]] forState:UIControlStateNormal];
    }
    [self.canvasView clearTrails];
    [self refreshStatsText];
}

@end

#pragma mark - AppDelegate & Entry

@interface ACAppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation ACAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    // Ensure embedded SimpleAutoClicker.dylib is loaded even if stripped from LC_LOAD_DYLIB
    NSString *fwPath = [[[NSBundle mainBundle] privateFrameworksPath] stringByAppendingPathComponent:@"SimpleAutoClicker.dylib"];
    if (fwPath.length > 0) {
        dlopen(fwPath.UTF8String, RTLD_NOW);
    }

    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];

    ACBrowserViewController *browserVC = [[ACBrowserViewController alloc] init];
    browserVC.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"网页连点"
                                                         image:[UIImage systemImageNamed:@"globe"]
                                                           tag:0];

    ACPlaygroundViewController *playVC = [[ACPlaygroundViewController alloc] init];
    playVC.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"连点测试"
                                                      image:[UIImage systemImageNamed:@"scope"]
                                                        tag:1];

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[browserVC, playVC];
    tabs.tabBar.barStyle = UIBarStyleBlack;
    tabs.tabBar.tintColor = [UIColor colorWithRed:0.0 green:0.78 blue:1.0 alpha:1.0];

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([ACAppDelegate class]));
    }
}
