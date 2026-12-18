Name:           droid-netd-stub
Version:        1.0
Release:        1
Summary:        Minimal netd service for the Qualcomm modem data stack
License:        MIT
URL:            https://github.com/andreasneofytou/sailfish-pdx234
Source0:        %{name}-%{version}.tar.bz2
BuildRequires:  pkgconfig(libgbinder)
BuildRequires:  pkgconfig(glib-2.0)
BuildRequires:  pkgconfig(systemd)

%description
Qualcomm's netmgrd waits for android.system.net.netd@1.1::INetd at startup, and
mobile data fails until it is there. This provides the service without touching
the network configuration, so that connman keeps managing it.

%prep
%setup -q -n %{name}-%{version}

%build
%make_build

%install
install -D -m 755 %{name} %{buildroot}%{_libexecdir}/%{name}
install -D -m 644 %{name}.service %{buildroot}%{_unitdir}/%{name}.service
install -d %{buildroot}%{_unitdir}/multi-user.target.wants
ln -s ../%{name}.service %{buildroot}%{_unitdir}/multi-user.target.wants/%{name}.service

%files
%defattr(-,root,root,-)
%{_libexecdir}/%{name}
%{_unitdir}/%{name}.service
%{_unitdir}/multi-user.target.wants/%{name}.service
