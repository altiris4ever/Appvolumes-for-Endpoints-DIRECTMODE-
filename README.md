Different scripts and tools to install and capture offline installed (directmode) appvolumes packages! 

1.First you have to use the script "install Appvolumestools.ps1". That require "App Volumes Tools.msi" from Omnissa with a version bigger than 2412 on your vm and then take a snapshot with that installed.


2.Revert the vm to clean state.


3.Drop my "install_appvolumes_psadt_msi_english.bat" file inside your psadt toolkit folder or a folder with only one msi file (will not work with more than one msi in a dir, then you better create yourself an psadt running several msi's)


4.If you want to get the version info as part of msi and vhd file names, change line 8 in "install_appvolumes_psadt_msi_english.bat" from: 'set "INCLUDE_VERSION_IN_NAME=0"' into 'set "INCLUDE_VERSION_IN_NAME=1"'


5.Start the "install_appvolumes_psadt_msi_english.bat" file as admin. It should then run your silent installer and restart the computer after it finished.


6.When the computer reboots you have to click on the appvolumes box if UAT is enabled at least and it will finish capture and create your files. and they will be put in C:\Temp\Packages\%APP_NAME% taken from the msi filename or psadt version. Change output dir here: set "PKG_BASE=C:\Temp\Packages"
