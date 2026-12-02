/*
SceneDelegate.m - Delegate for managing app window lifecycle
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

#import "SceneDelegate.h"
#import "AppDelegate.h"
#import "ViewController.h"
#import "SettingsView.h"

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
	if (![scene isKindOfClass:[UIWindowScene class]])
		return;

	UIWindowScene *windowScene = (UIWindowScene *)scene;
	self.window = [[UIWindow alloc] initWithWindowScene:windowScene];

	self.gamesController = [[GamesViewController alloc] init];
	self.settingsController = [[SettingsViewController alloc] init];
	self.settingsNavController = [[UINavigationController alloc] initWithRootViewController:self.settingsController];
	UINavigationController *gamesNavController = [[UINavigationController alloc] initWithRootViewController:self.gamesController];

	self.gamesController.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Games"
		image:[UIImage systemImageNamed:@"gamecontroller.fill"] tag:0];
	self.settingsController.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Settings"
		image:[UIImage systemImageNamed:@"gear"] tag:1];

	self.navController = [[UITabBarController alloc] init];
	[self.navController setViewControllers:@[gamesNavController, self.settingsNavController] animated:NO];
	self.window.rootViewController = self.navController;
	[self.window makeKeyAndVisible];

	AppDelegate *appDelegate = (AppDelegate *)UIApplication.sharedApplication.delegate;
	appDelegate.window = self.window;
	appDelegate.gamesController = (GamesViewController *)self.gamesController;
	appDelegate.gamesNavController = gamesNavController;
	appDelegate.settingsController = self.settingsController;
	appDelegate.settingsNavController = self.settingsNavController;
	appDelegate.tabNavController = self.navController;

	NSLog(@"Xash launcher scene attached: %.0f x %.0f points, scale %.2f",
		self.window.bounds.size.width, self.window.bounds.size.height, windowScene.screen.scale);
}

- (void)sceneDidDisconnect:(UIScene *)scene {
	if (self.window)
	{
		AppDelegate *appDelegate = (AppDelegate *)UIApplication.sharedApplication.delegate;
		if (appDelegate.window == self.window)
			appDelegate.window = nil;
	}
	self.window = nil;
}

@end
