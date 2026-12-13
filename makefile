
# List of available projects
PROJECTS := client ebs players extensions extensions_local

# Folder in which the player interface is sent
PLAYERS_SUBFOLER := cheminots

# Folders to keep during web server cleanup
FOLDER_TO_KEEP := .well-known cgi-bin $(PLAYERS_SUBFOLER)

# Internal variables
BASE_FOLDER := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
WEB_BUILD_FOLDER := build/web

# Twitch extensions must be compiled with an old Flutter (see .fvmrc, 3.27.4) because
# they need "--web-renderer html": every newer renderer relies on WebAssembly, which the
# Twitch Content Security Policy blocks. The sources are copied to LEGACY_FOLDER and
# downgraded (material_ui -> flutter/material, newer plugin dependencies pinned back).
LEGACY_FOLDER := $(BASE_FOLDER).legacy_extensions_src

# Make targets
.PHONY: all list $(PROJECTS) legacy_extensions_src

all: list

list:
	@echo "Available projects:"
	@for project in $(PROJECTS); do \
		echo "  - $$project"; \
	done

client:
	@echo "Building CLIENT project..."; \
	PROJECT_FOLDER=$(BASE_FOLDER)/client; \
	cd $${PROJECT_FOLDER}; \
	flutter clean; \
	flutter pub get; \
	flutter build web --release; \
	cd $(BASE_FOLDER); \
	# Make sure the authentication are provided (TRAIN_DE_MOTS_SSH_USER, TRAIN_DE_MOTS_SSH_SERVER, TRAIN_DE_MOTS_SSH_FOLDER_CLIENT) \
	if [ -z "$${TRAIN_DE_MOTS_SSH_USER}" ] || [ -z "$${TRAIN_DE_MOTS_SSH_SERVER}" ] || [ -z "$${TRAIN_DE_MOTS_SSH_FOLDER_CLIENT}" ]; then \
		echo "ERROR -- TRAIN_DE_MOTS_SSH_USER, TRAIN_DE_MOTS_SSH_SERVER, or TRAIN_DE_MOTS_SSH_FOLDER_CLIENT is not set. Please set them before building."; \
		exit 1; \
	fi; \
	ssh $${TRAIN_DE_MOTS_SSH_USER}@$${TRAIN_DE_MOTS_SSH_SERVER} "cd $${TRAIN_DE_MOTS_SSH_FOLDER_CLIENT} && find . -mindepth 1 -maxdepth 1 $(addprefix ! -name ,$(FOLDER_TO_KEEP)) -exec rm -rf {} +"; \
	rsync -azvP $${PROJECT_FOLDER}/$(WEB_BUILD_FOLDER)/ $${TRAIN_DE_MOTS_SSH_USER}@$${TRAIN_DE_MOTS_SSH_SERVER}:$${TRAIN_DE_MOTS_SSH_FOLDER_CLIENT}; \
	echo "Project built and sent successfully."

ebs:
	@echo "Building EBS project..."; \
	PROJECT_FOLDER=$(BASE_FOLDER)/ebs; \
	cd $${PROJECT_FOLDER}; \
	dart pub get; \
	dart build cli --target bin/train_de_mots_ebs.dart; \
	cd $(BASE_FOLDER); 

players:
	@echo "Building PLAYERS project..."; \
	PROJECT_FOLDER=$(BASE_FOLDER)/frontend; \
	cd $${PROJECT_FOLDER}; \
	flutter clean; \
	flutter pub get; \
	flutter build web --wasm --release --base-href "/cheminots/" --dart-define=USE_TWITCH_PROVIDER=false; \
	# The Twitch extension helper is only needed when running as an extension \
	sed -i '/extension-files.twitch.tv/d' $(WEB_BUILD_FOLDER)/index.html; \
	cd $(BASE_FOLDER); \
	# Make sure the authentication are provided (TRAIN_DE_MOTS_SSH_USER, TRAIN_DE_MOTS_SSH_SERVER, TRAIN_DE_MOTS_SSH_FOLDER_CLIENT) \
	if [ -z "$${TRAIN_DE_MOTS_SSH_USER}" ] || [ -z "$${TRAIN_DE_MOTS_SSH_SERVER}" ] || [ -z "$${TRAIN_DE_MOTS_SSH_FOLDER_CLIENT}" ]; then \
		echo "ERROR -- TRAIN_DE_MOTS_SSH_USER, TRAIN_DE_MOTS_SSH_SERVER, or TRAIN_DE_MOTS_SSH_FOLDER_CLIENT is not set. Please set them before building."; \
		exit 1; \
	fi; \
	ssh $${TRAIN_DE_MOTS_SSH_USER}@$${TRAIN_DE_MOTS_SSH_SERVER} "cd $${TRAIN_DE_MOTS_SSH_FOLDER_CLIENT}/$(PLAYERS_SUBFOLER) && find . -mindepth 1 -maxdepth 1 $(addprefix ! -name ,$(FOLDER_TO_KEEP)) -exec rm -rf {} +"; \
	rsync -azvP $${PROJECT_FOLDER}/$(WEB_BUILD_FOLDER)/ $${TRAIN_DE_MOTS_SSH_USER}@$${TRAIN_DE_MOTS_SSH_SERVER}:$${TRAIN_DE_MOTS_SSH_FOLDER_CLIENT}/$(PLAYERS_SUBFOLER); \
	echo "Project built and sent successfully."

legacy_extensions_src:
	@echo "Preparing the legacy (Flutter 3.27) sources of the extensions..."; \
	rm -rf $(LEGACY_FOLDER); \
	mkdir -p $(LEGACY_FOLDER); \
	rsync -a --exclude build --exclude .dart_tool --exclude .git --exclude pubspec.lock $(BASE_FOLDER)common $(BASE_FOLDER)frontend $(BASE_FOLDER)configuration $(LEGACY_FOLDER)/; \
	grep -rl --include=*.dart "package:material_ui/material_ui.dart" $(LEGACY_FOLDER) | xargs -r sed -i "s#package:material_ui/material_ui.dart#package:flutter/material.dart#"; \
	find $(LEGACY_FOLDER) -name pubspec.yaml -exec sed -i '/^\s*material_ui:/d' {} +; \
	sed -i 's/cupertino_icons: .*/cupertino_icons: ^1.0.8/; s/flutter_secure_storage: .*/flutter_secure_storage: ^10.0.0-beta.4/; s/sqlite3: .*/sqlite3: ^2.9.0/' $(LEGACY_FOLDER)/common/plugins/twitch_manager/pubspec.yaml

extensions: legacy_extensions_src
	@echo "Building EXTENSIONS project..."; \
	CONFIGURATION_FOLDER=$(LEGACY_FOLDER)/configuration; \
	FRONTEND_FOLDER=$(LEGACY_FOLDER)/frontend; \
	TARGET_FOLDER=$(BASE_FOLDER)/build; \
	echo "Building extensions..."; \
	cd $${CONFIGURATION_FOLDER} && fvm flutter clean && fvm flutter pub get && fvm flutter build web --no-web-resources-cdn --web-renderer html --release --dart-define=USE_TWITCH_PROVIDER=true; \
	cd $${FRONTEND_FOLDER}	    && fvm flutter clean && fvm flutter pub get && fvm flutter build web --no-web-resources-cdn --web-renderer html --release --dart-define=USE_TWITCH_PROVIDER=true; \
	cd $${BASE_FOLDER}; \
	rm -rf $${TARGET_FOLDER}; \
	mkdir $${TARGET_FOLDER}; \
	cp -r $${CONFIGURATION_FOLDER}/$(WEB_BUILD_FOLDER)/ $${TARGET_FOLDER}/configuration/; \
	cp -r $${FRONTEND_FOLDER}/$(WEB_BUILD_FOLDER)/ $${TARGET_FOLDER}/frontend/; \
	# Twitch serves extensions from a relative path, so the <base> tag must be removed \
	sed -i '/<base href=/d' $${TARGET_FOLDER}/frontend/index.html; \
	cd $${TARGET_FOLDER}; \
	zip -r extensions.zip configuration frontend; \
	cd $(BASE_FOLDER);

extensions_local: legacy_extensions_src
	@echo "Building EXTENSIONS project..."; \
	CONFIGURATION_FOLDER=$(LEGACY_FOLDER)/configuration; \
	FRONTEND_FOLDER=$(LEGACY_FOLDER)/frontend; \
	TARGET_FOLDER=$(BASE_FOLDER)/build; \
	echo "Building extensions..."; \
	cd $${CONFIGURATION_FOLDER}  && fvm flutter clean && fvm flutter pub get && fvm flutter build web --no-web-resources-cdn --web-renderer html --profile --dart-define=USE_TWITCH_PROVIDER=true --dart-define=USE_LOCAL_EBS=true; \
	cd $${FRONTEND_FOLDER}       && fvm flutter clean && fvm flutter pub get && fvm flutter build web --no-web-resources-cdn --web-renderer html --profile --dart-define=USE_TWITCH_PROVIDER=true --dart-define=USE_LOCAL_EBS=true; \
	cd $${BASE_FOLDER}; \
	rm -rf $${TARGET_FOLDER}; \
	mkdir $${TARGET_FOLDER}; \
	cp -r $${CONFIGURATION_FOLDER}/$(WEB_BUILD_FOLDER)/ $${TARGET_FOLDER}/configuration/; \
	cp -r $${FRONTEND_FOLDER}/$(WEB_BUILD_FOLDER)/ $${TARGET_FOLDER}/frontend/; \
	# Twitch serves extensions from a relative path, so the <base> tag must be removed \
	sed -i '/<base href=/d' $${TARGET_FOLDER}/frontend/index.html; \
	cd $${TARGET_FOLDER}; \
	zip -r extensions.zip configuration frontend; \
	cd $(BASE_FOLDER);
