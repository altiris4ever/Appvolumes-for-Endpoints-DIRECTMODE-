This is a small wrapper script for capturing applications and creating appvolumes applications silent on a clean virtual w11 machine.
1.First you have to install "App Volumes Tools.msi" from Omnissa on your vm and then take a snapshot with that installed.
2.Revert the vm to clean state.
3.Drop this .bat file inside the psadt toolkit folder or a folder with only one msi file (will not work with more than one msi in a dir, then you better create yourseld an psadt running several msi's)
4.If you want to get the version info into the captures msi and vhd file change line 7 from: set "INCLUDE_VERSION_IN_NAME=0" into set "INCLUDE_VERSION_IN_NAME=1"
5.Start the bat file as admin. It should then run your silent install and restart the computer after it finished.
6.When the computer reboots you have to click on the appvolumes box if UAT is enabled at least and it will finish capture and create your files. and they will be put in c:\temp\
