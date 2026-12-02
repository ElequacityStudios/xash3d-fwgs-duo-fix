/*
AppDelegate.m - Delegate for managing app lifecycle
Copyright (C) 2026 Xash3D FWGS contributors

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.
*/

#import "AppDelegate.h"
#import "SceneDelegate.h"
#import "SettingsView.h"
#import "dlfcn.h"
#import "Alert.h"
#import "Downloader.h"
#import <AppTrackingTransparency/AppTrackingTransparency.h>

NSURL *documentsDirctory;
NSString *libraryDirectory;

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
	documentsDirctory = [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask][0];
	NSString *logsdir = [documentsDirctory.path stringByAppendingPathComponent:@"launcherlogs.log"];
	[NSFileManager.defaultManager createFileAtPath:logsdir contents:nil attributes:nil];
	//freopen([logsdir fileSystemRepresentation], "a+", stderr);
	//freopen([logsdir fileSystemRepresentation], "a+", stdout);

	[NSFileManager.defaultManager createFileAtPath:[documentsDirctory.path stringByAppendingPathComponent:@"Add game folders here"] contents:nil attributes:nil];

	libraryDirectory = NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES)[0];

	if (@available(iOS 14, *))
	{
		[ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:^(ATTrackingManagerAuthorizationStatus status){}];
	}
	[LibDownloader fetchManifest];
	return YES;
}

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options {
	UISceneConfiguration *configuration = [[UISceneConfiguration alloc] initWithName:@"Default Configuration" sessionRole:connectingSceneSession.role];
	configuration.delegateClass = [SceneDelegate class];
	return configuration;
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes)
	{
		if (![scene isKindOfClass:[UIWindowScene class]] || scene.activationState != UISceneActivationStateForegroundActive)
			continue;

		SceneDelegate *sceneDelegate = (SceneDelegate *)scene.delegate;
		if ([sceneDelegate.gamesController isKindOfClass:[GamesViewController class]])
			[(GamesViewController *)sceneDelegate.gamesController updateGameDirs];
	}
}

int (*Host_main)(int, char **, const char *, int, const char*);

- (void)runEngine:(__weak Game *)game {
	if (![game isLoadable])
	{
		if (![game signGame])
		{
			// Runtime signing is optional for libraries that are already signed by
			// the IPA installation process. Preserve the launch behaviour when no
			// P12 is configured; an unsuccessful signing attempt must not suppress
			// the engine startup.
			NSLog(@"Runtime signing was unavailable for %@; continuing with engine startup.", game.gameInfo->title);
		}
	}

	void *engineHandle = dlopen([NSBundle.mainBundle pathForResource:@"libxash" ofType:@"dylib"].UTF8String, RTLD_NOW);
	if (!engineHandle)
	{
		[Alert displayErrorAlertWithMessage:[NSString stringWithFormat:@"Failed to open engine: %s", dlerror()]];
		return;
	}

	Host_main = dlsym(engineHandle, "Host_Main");
	if (!Host_main)
	{
		[Alert displayErrorAlertWithMessage:[NSString stringWithFormat:@"The Xash engine library is missing Host_Main: %s", dlerror() ?: "unknown symbol error"]];
		return;
	}

	NSString *savedArgs = [NSUserDefaults.standardUserDefaults objectForKey:[game.gameDir stringByAppendingString:@" Launch Args"]];

	if (!savedArgs)
		savedArgs = @"-log -dev 2";

	if (![game.gameDir isEqualToString:@"valve"])
		savedArgs = [savedArgs stringByAppendingFormat:@" -game %@", game.gameDir];

	NSArray<NSString*> *args = [savedArgs componentsSeparatedByString:@" "];
	char **argv = calloc(args.count + 2, sizeof(char*));

	for (int i = 0; i < args.count; i++)
		argv[i + 1] = strdup(args[i].UTF8String);

	int argc = (int)args.count + 1;
	argv[argc] = 0;

	// Tear down the launcher scene before handing the main thread to the engine.
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes)
	{
		if (![scene isKindOfClass:[UIWindowScene class]])
			continue;

		SceneDelegate *sceneDelegate = (SceneDelegate *)scene.delegate;
		sceneDelegate.window.hidden = YES;
		sceneDelegate.window.rootViewController = nil;
		sceneDelegate.window = nil;
	}

	self.window = nil;
	self.gamesNavController = nil;
	self.gamesController = nil;
	self.settingsNavController = nil;
	self.settingsController = nil;
	self.tabNavController = nil;

	[NSFileManager.defaultManager changeCurrentDirectoryPath:documentsDirctory.path];

	int ret = Host_main(argc, argv, DEFAULT_GAMEDIR, 0, "");
	NSLog(@"Engine returned: %d", ret);
	exit(ret);
}

@end
