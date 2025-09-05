Different scripts and tools to install and capture offline installed (directmode) appvolumes packages! 

1: First you have to use the script "install Appvolumestools.ps1". That require "App Volumes Tools.msi" from Omnissa with a version bigger than 2412 on your vm and then take a snapshot with that installed and turn off UAC.


2: Revert the vm to clean state.


3: Drop my "install_appvolumes_psadt_msi_english.bat" file inside your psadt toolkit folder or a folder with only one msi file (will not work with more than one msi in a dir, then you better create yourself an psadt running several msi's)


4: If you don't want to get the version info as part of msi and vhd file names, change line 8 in "install_appvolumes_psadt_msi_english.bat" from: 'set "INCLUDE_VERSION_IN_NAME=1"' into 'set "INCLUDE_VERSION_IN_NAME=0"'


5: Start the "install_appvolumes_psadt_msi_english.bat" file as admin. It should then run your silent installer and restart the computer after it finished.


6: When the computer reboots you have to click on the appvolumes box if UAT is enabled at least and it will finish capture and create your files. and they will be put in C:\Temp\Packages\%APP_NAME% taken from the msi filename or psadt version. Change output dir here: set "PKG_BASE=C:\Temp\Packages"

7: Copy package files to your software repository

8: Install the latest "App Volumes Agent.msi" into your test vm with the following commandline: "msiexec.exe /i "App Volumes Agent.msi" /qn REBOOT=ReallySuppress DIRECT=1 LICENSEKEY=xxxxx-xxxxx-xxxxx-xxxxx-xxxxx-xxxxx" and reboot and take a snaphot after it is installed.

9: Navigate to your software repository and copy or install the msi file from the folder: : 'msiexec.exe /i "package.msi" /qn' Several install switches available for more install options. 

10: Test package on the machine. 


11: Test Uninstall with commandline 'msiexec.exe /x "package.msi" /qn' and be aware that with the current release (2506) of Appvolumes we need to log out and in or reboot computer to remove the old package ( Rumors say this may be fixed in a later release )

11: Upload package into your preferd deployment system (Intune, Workspace 1, Altiris or SCCM), I also like to wrap the 3 files (.msi,.vhd,.json) inside our companybranded PSADT wrapper.

