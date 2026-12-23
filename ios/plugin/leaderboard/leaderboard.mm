#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#ifdef VERSION_4_0
#include "core/object/class_db.h"
#else
#include "core/class_db.h"
#endif

#include "leaderboard.h"
#import <GameKit/GameKit.h>
#import "game_center_delegate.h"

Leaderboard *Leaderboard::instance = NULL;
static GodotGameCenterDelegate *gameCenterDelegate = nil;

Leaderboard::Leaderboard() {
    instance = this;
    gameCenterDelegate = [[GodotGameCenterDelegate alloc] init];
    NSLog(@"initialize leaderboard");
}

Leaderboard::~Leaderboard() {
    if (instance == this) {
        instance = NULL;
    }
    if (gameCenterDelegate) {
        gameCenterDelegate = nil;
    }
    NSLog(@"deinitialize leaderboard");
}

Leaderboard *Leaderboard::get_singleton() {
    return instance;
};

void Leaderboard::_bind_methods() {
    ADD_SIGNAL(MethodInfo("on_leaderboard_error", PropertyInfo(Variant::STRING, "error_code")));
    ADD_SIGNAL(MethodInfo("on_leaderboard_event", PropertyInfo(Variant::STRING, "event_code")));
    ADD_SIGNAL(MethodInfo("on_authenticated", PropertyInfo(Variant::BOOL, "is_authenticated")));
    ADD_SIGNAL(MethodInfo("on_high_score_fetched", PropertyInfo(Variant::INT, "highscore")));

    ClassDB::bind_method("isAuthenticated", &Leaderboard::isAuthenticated);
    ClassDB::bind_method("check_authenticated", &Leaderboard::check_authenticated);
    ClassDB::bind_method("signIn", &Leaderboard::signIn);
    ClassDB::bind_method("fetchHighScore", &Leaderboard::fetchHighScore);
    ClassDB::bind_method("submitHighScore", &Leaderboard::submitHighScore);
    ClassDB::bind_method("show", &Leaderboard::show);
}

bool Leaderboard::isAuthenticated() {
    GKLocalPlayer *localPlayer = [GKLocalPlayer localPlayer];
    return localPlayer.isAuthenticated;
}

// Game Center có thể gọi lại từ thread khác, mà signal của Godot thì phải ở main thread.
// Plugin cũng có thể đã bị giải phóng lúc đó, nên lấy lại instance chứ không giữ "this".
static void run_on_main(void (^block)(Leaderboard *plugin)) {
    dispatch_async(dispatch_get_main_queue(), ^{
        Leaderboard *plugin = Leaderboard::get_singleton();
        if (plugin) {
            block(plugin);
        }
    });
}

static void emit_error(const char *error_code) {
    run_on_main(^(Leaderboard *plugin) {
        plugin->emit_signal("on_leaderboard_error", error_code);
    });
}

static void emit_event(const char *event_code) {
    run_on_main(^(Leaderboard *plugin) {
        plugin->emit_signal("on_leaderboard_event", event_code);
    });
}

static void emit_authenticated(bool is_authenticated) {
    run_on_main(^(Leaderboard *plugin) {
        plugin->emit_signal("on_authenticated", is_authenticated);
    });
}

static void emit_high_score(int64_t score) {
    run_on_main(^(Leaderboard *plugin) {
        plugin->emit_signal("on_high_score_fetched", score);
    });
}

static NSString *to_ns_string(const String &text) {
    NSString *result = [NSString stringWithUTF8String:text.utf8().get_data()];
    return result != nil ? result : @"";
}

// Hàm bổ trợ lấy window an toàn trên iOS 13+
static UIWindow *find_window() {
    UIWindow *window = nil;

    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            // Other kinds of scene (CarPlay...) don't have windows
            if (![scene isKindOfClass:[UIWindowScene class]]) {
                continue;
            }

            UIWindow *sceneWindow = ((UIWindowScene *)scene).windows.firstObject;
            if (sceneWindow == nil) {
                continue;
            }

            window = sceneWindow;
            if (scene.activationState == UISceneActivationStateForegroundActive) {
                break;
            }
        }
    }

    if (window == nil) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        window = [UIApplication sharedApplication].keyWindow;
#pragma clang diagnostic pop
    }

    return window;
}

// Controller đang hiển thị trên cùng, vì không present được lên controller đang present cái khác
static UIViewController *find_top_controller() {
    UIViewController *controller = find_window().rootViewController;

    while (controller.presentedViewController != nil) {
        controller = controller.presentedViewController;
    }

    return controller;
}

bool Leaderboard::check_authenticated() {
    bool is_authenticated = isAuthenticated();
    emit_authenticated(is_authenticated);
    return is_authenticated;
}

void Leaderboard::signIn() {
    if (isAuthenticated()) {
        emit_authenticated(true);
        return;
    }

    // Game Center giữ handler này và sẽ gọi lại mỗi khi trạng thái đăng nhập thay đổi
    [GKLocalPlayer localPlayer].authenticateHandler = ^(UIViewController *login_controller, NSError *error) {
        if (login_controller == nil) {
            if (error != nil) {
                NSLog(@"[GodotLeaderboard] Sign in: %@", error);
            }
            emit_authenticated([GKLocalPlayer localPlayer].isAuthenticated);
            return;
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            UIViewController *controller = find_top_controller();
            if (controller == nil) {
                emit_error("ERROR_INIT_NO_ROOT");
                emit_authenticated(false);
                return;
            }

            [controller presentViewController:login_controller animated:YES completion:nil];
        });
    };
}

void Leaderboard::fetchHighScore(const String &leaderboard_id) {
    NSString *leaderboard_ns_id = to_ns_string(leaderboard_id);

    if (@available(iOS 14.0, *)) {
        [GKLeaderboard loadLeaderboardsWithIDs:@[leaderboard_ns_id] completionHandler:^(NSArray<GKLeaderboard *> *leaderboards, NSError *error) {
            GKLeaderboard *leaderboard = leaderboards.firstObject;
            if (error != nil || leaderboard == nil) {
                NSLog(@"[GodotLeaderboard] Can't load leaderboard: %@", error);
                emit_error("ERROR_FETCH_HIGHSCORE_FAILED");
                return;
            }

            [leaderboard loadEntriesForPlayerScope:GKLeaderboardPlayerScopeGlobal
                                         timeScope:GKLeaderboardTimeScopeAllTime
                                             range:NSMakeRange(1, 1)
                                 completionHandler:^(GKLeaderboardEntry *local_entry, NSArray<GKLeaderboardEntry *> *entries, NSInteger total, NSError *entries_error) {
                if (entries_error != nil) {
                    NSLog(@"[GodotLeaderboard] Can't load score: %@", entries_error);
                    emit_error("ERROR_FETCH_HIGHSCORE_FAILED");
                } else if (local_entry == nil) {
                    emit_error("PLAYER_NO_SCORE");
                } else {
                    emit_high_score((int64_t)local_entry.score);
                }
            }];
        }];
        return;
    }

    // Fallback cho iOS cũ (Dưới iOS 14)
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    GKLeaderboard *leaderboard = [[GKLeaderboard alloc] init];
    leaderboard.identifier = leaderboard_ns_id;
    leaderboard.playerScope = GKLeaderboardPlayerScopeGlobal;
    leaderboard.timeScope = GKLeaderboardTimeScopeAllTime;

    [leaderboard loadScoresWithCompletionHandler:^(NSArray<GKScore *> *scores, NSError *error) {
        if (error != nil) {
            emit_error("ERROR_FETCH_HIGHSCORE_FAILED");
        } else if (leaderboard.localPlayerScore == nil) {
            emit_error("PLAYER_NO_SCORE");
        } else {
            emit_high_score((int64_t)leaderboard.localPlayerScore.value);
        }
    }];
#pragma clang diagnostic pop
}

void Leaderboard::submitHighScore(const String &leaderboard_id, const int &score) {
    NSString *leaderboard_ns_id = to_ns_string(leaderboard_id);

    void (^on_completed)(NSError *) = ^(NSError *error) {
        if (error != nil) {
            NSLog(@"[GodotLeaderboard] Submit score: %@", error);
        }
        emit_event(error == nil ? "EVENT_SUBMIT_SCORE_OK" : "EVENT_SUBMIT_SCORE_ERROR");
    };

    // Sử dụng API mới từ iOS 14+ để submit điểm thẳng vào Leaderboard ID
    if (@available(iOS 14.0, *)) {
        [GKLeaderboard submitScore:score
                           context:0
                            player:[GKLocalPlayer localPlayer]
                    leaderboardIDs:@[leaderboard_ns_id]
                 completionHandler:on_completed];
        return;
    }

    // Fallback cho iOS cũ (Dưới iOS 14)
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    GKScore *reporter = [[GKScore alloc] initWithLeaderboardIdentifier:leaderboard_ns_id];
    reporter.value = score;
    [GKScore reportScores:@[ reporter ] withCompletionHandler:on_completed];
#pragma clang diagnostic pop
}

void Leaderboard::show(const String &leaderboard_id) {
    NSString *leaderboard_ns_id = to_ns_string(leaderboard_id);

    // GKGameCenterViewController bị deprecated từ iOS 26 và có thể hiện màn hình trống,
    // nên iOS 18+ dùng GKAccessPoint
#if defined(__IPHONE_18_0) && __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_18_0
    if (@available(iOS 18.0, *)) {
        UIWindow *window = find_window();

        // Chưa đăng nhập thì bảng xếp hạng không mở được
        if (window == nil || !isAuthenticated()) {
            emit_error("ERROR_CANT_SHOW_LEADERBOARD");
            return;
        }

        GKAccessPoint *access_point = [GKAccessPoint shared];
        access_point.parentWindow = window;
        [access_point triggerAccessPointWithLeaderboardID:leaderboard_ns_id
                                              playerScope:GKLeaderboardPlayerScopeGlobal
                                                timeScope:GKLeaderboardTimeScopeAllTime
                                                  handler:^{}];
        return;
    }
#endif

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    GKGameCenterViewController *controller = nil;

    if (@available(iOS 14.0, *)) {
        controller = [[GKGameCenterViewController alloc] initWithLeaderboardID:leaderboard_ns_id
                                                                   playerScope:GKLeaderboardPlayerScopeGlobal
                                                                     timeScope:GKLeaderboardTimeScopeAllTime];
    } else {
        controller = [[GKGameCenterViewController alloc] init];
        controller.viewState = GKGameCenterViewControllerStateLeaderboards;
        controller.leaderboardIdentifier = leaderboard_ns_id;
        controller.leaderboardTimeScope = GKLeaderboardTimeScopeAllTime;
    }

    UIViewController *top_controller = find_top_controller();

    if (controller == nil || top_controller == nil) {
        emit_error("ERROR_CANT_SHOW_LEADERBOARD");
        return;
    }

    controller.gameCenterDelegate = gameCenterDelegate;
    [top_controller presentViewController:controller animated:YES completion:nil];
#pragma clang diagnostic pop
}

void Leaderboard::game_center_closed() {
    // Tùy biến xử lý khi đóng cửa sổ
}
