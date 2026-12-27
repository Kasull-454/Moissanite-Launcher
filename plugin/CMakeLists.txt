ecm_add_qml_module(moissaniteplugin URI "org.moissanite.launcher.private" GENERATE_PLUGIN_SOURCE)

target_sources(moissaniteplugin PRIVATE blurbehind.cpp blurbehind.h)
target_link_libraries(moissaniteplugin PRIVATE Qt6::Gui Qt6::Qml KF6::WindowSystem)

ecm_finalize_qml_module(moissaniteplugin DESTINATION ${KDE_INSTALL_QMLDIR})
