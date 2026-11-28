cmake_minimum_required(VERSION 3.21)
project(raspad-launcher VERSION 2.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick)
find_package(Qt6 6.5 QUIET COMPONENTS LinguistTools)
qt_standard_project_setup(REQUIRES 6.5)
if(QT_KNOWN_POLICY_QTP0004)
    qt_policy(SET QTP0004 NEW)
endif()

qt_add_executable(raspad-launcher launcher/src/main.cpp)

qt_add_qml_module(raspad-launcher
    URI RaspadLauncher
    VERSION 1.0
    NO_IMPORT_SCAN
    QML_FILES
        launcher/qml/Main.qml
        launcher/qml/Run.qml
        launcher/qml/desktopentry.js
        launcher/qml/execvalueparser.js
        launcher/qml/xdgdirectories.js
    SOURCES
        launcher/src/process.h
        launcher/src/fileinfo.h
        launcher/src/processenvironment.h
        launcher/src/launcherconfig.h
        launcher/src/iconprovider.h
    RESOURCES
        launcher/images/Accessories.png
        launcher/images/Education.png
        launcher/images/Games.png
        launcher/images/Graphics.png
        launcher/images/Help.png
        launcher/images/Home.png
        launcher/images/Internet.png
        launcher/images/Office.png
        launcher/images/Preferences.png
        launcher/images/Programming.png
        launcher/images/Radio.svg
        launcher/images/Run.png
        launcher/images/SoundNVideo.png
        launcher/images/logo.png
        launcher/images/shutdown.png
)

target_include_directories(raspad-launcher PRIVATE launcher/src)
target_link_libraries(raspad-launcher PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)

# Translations are optional: without Qt Linguist tools the launcher is built in English only.
if(Qt6LinguistTools_FOUND)
    qt_add_translations(raspad-launcher
        TS_FILES
            launcher/translations/raspad-launcher_de.ts
            launcher/translations/raspad-launcher_it.ts
            launcher/translations/raspad-launcher_zh_CN.ts
        RESOURCE_PREFIX /i18n
    )
else()
    message(STATUS "Qt6 LinguistTools not found: building without translations")
endif()

include(GNUInstallDirs)
install(TARGETS raspad-launcher RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(PROGRAMS packaging/raspad-launcher-helper DESTINATION ${CMAKE_INSTALL_BINDIR})
# The panel starts the launcher with the session's PATH, which may not contain the install prefix.
configure_file(packaging/raspad-launcher.desktop.in raspad-launcher.desktop @ONLY)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/raspad-launcher.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
install(FILES data/raspad-launcher.png DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/48x48/apps)

# Tests: pure JavaScript modules (Exec parser, desktop entry parser, XDG dirs), run with qmltestrunner.
enable_testing()
find_program(QMLTESTRUNNER NAMES qmltestrunner qmltestrunner6
    HINTS /usr/lib/qt6/bin ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS})
if(QMLTESTRUNNER)
    add_test(NAME js-modules
        COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tests
        WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR})
    set_tests_properties(js-modules PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
endif()
