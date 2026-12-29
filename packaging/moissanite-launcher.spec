Name:           moissanite-launcher
Version:        0.4.0
Release:        1%{?dist}
Summary:        Search-first application launcher for KDE Plasma 6

License:        GPL-3.0-or-later
URL:            https://github.com/Kasull-454/Moissanite-Launcher
Source0:        %{url}/archive/v%{version}/Moissanite-Launcher-%{version}.tar.gz

BuildRequires:  cmake
BuildRequires:  extra-cmake-modules
BuildRequires:  gcc-c++
BuildRequires:  kf6-rpm-macros
BuildRequires:  cmake(Qt6Gui)
BuildRequires:  cmake(Qt6Qml)
BuildRequires:  cmake(KF6WindowSystem)

Requires:       plasma-workspace
# It was called BlackBird Launcher
Obsoletes:      blackbird-launcher < 0.3.0
Provides:       blackbird-launcher = %{version}-%{release}
Requires:       plasma-milou
Requires:       kf6-kwindowsystem%{?_isa}

%description
A search-first application launcher for KDE Plasma 6, with favorites, folders,
custom quick actions, commands in the search field and a translucent, blurred
background. The blur comes from a small QML plugin; the rest is QML.

%prep
%autosetup -n Moissanite-Launcher-%{version}

%build
%cmake_kf6
%cmake_build

%install
%cmake_install

%files
%license LICENSE
%doc README.md
%{_kf6_datadir}/plasma/plasmoids/org.moissanite.launcher/
%{_kf6_qmldir}/org/moissanite/launcher/private/

%changelog
* Tue Dec 29 2026 Omar Cavaleri - 0.4.0-1
- Column 2 shows the app categories, with Favorite Apps, Recent Apps and
  Recent Files around them; entries open on hover, or on click
- Folders and Settings in the side bar, which stays on the left
- Most used, favorites or nothing above all the apps; option to open on
  the favorites
- Quick actions removed

* Sun Dec 27 2026 Omar Cavaleri - 0.3.0-1
- Renamed from BlackBird Launcher to Moissanite Launcher, with the widget
  id org.moissanite.launcher

* Fri Dec 25 2026 Omar Cavaleri - 0.2.0-1
- Blur behind the translucent background, through a QML plugin
