# Configure Hardware to support Titan.

In this section we are working on getting installing kubernetes on the Host node.  

## Initial Titan server setup step 4

Unless you are in an F5 office near to the GS lab datacenter it is probably best to use one of the GS labs RDP servers to initiate the install.  The [GS lab RDP server details](https://docs.f5net.com/display/GSLAB/Global+Services+Labs+Home#GlobalServicesLabsHome-GloballyAvailableServices) can be found on confluence.  The seattle servers are rdp1-sea.gs.lab through rdp3-sea.gs.lab.

From the windows desktop you want to open the File explorer and map a network drive to the SyncedSoftware share \\software.sea.gs.lab.

![map drive](../images/idrac/map-network-drive.png)

Now launch a browser and navigate to the iDrac landing page.  This detail should have been provided to you as part of the checkout process.  However, the servers IP range runs from 10.154.251.127 to 132 for reference.

![step 1](../images/idrac/idrac-install-step1.png)

Once logged in launch the Virtual Console found in the bottom right corner by clicking on the image.  Once the Virtual console loads click on the **Virtual Media** menu bar option.

![step2](../images/idrac/idrac-install-step2.png)

Next click **Connect Virtual Media**.

![step3](../images/idrac/idrac-install-step3.png)

Now click **Choose file**

![step4](../images/idrac/idrac-install-step4.png)

Locate your mapped drive and then navigate to your desired Linux OS.  The recommendation is to use **Ubuntu 22.04 live server** at this time. Click **Open**.

![step5](../images/idrac/idrac-install-step5.png)

Now click Map Device and then Close.

![step6](../images/idrac/idrac-install-step6.png)

Now we want to shut the server down, Click Power and then select Graceful Shutdown.

![step 7](../images/idrac/idrac-install-step7.png)

Click **Yes** to confirm the shutdown. Once you see the message System is powered off wait a couple seconds and then click Power on the Menu bar again click **Power the system on**.

![step 8](../images/idrac/idrac-install-step8.png)

Now we want to launch the Keyboard menu option and wait for the BIOS menu to show on the left side of the screen.  We are looking for the option **F10 = Lifecycle Controller (Config, iDrac, Update FW, Install OS)** Press F10 on the virtual keyboard to load the Lifecycle Controller.

>**Note**: The top menu bar should indicate that you have 1 device mapped and display the ISO file name.

![step 9](../images/idrac/idrac-install-step9.png)

Now select OS Deployment from the left side menu

![step 10](../images/idrac/idrac-install-step10.png)

Click **Deploy OS**

It is unlikely that you will need to configure RAID first.  But, if you do Raid 1 or a Mirror is the recommended configuration for the 2 available disks.

Select **Go Directly to OS Deployment** and click **Next**.

On Step 2 of 5 accept the default settings but change the Available Operating System to Any Other Operating System unless you are installing Red Hat linux or a Red Hat based distribution.  Click Next.

![step 11](../images/idrac/idrac-install-step11.png)

Step 3 or 5 leave **Manual Install** selected and click **Next** again.

Step 4 or 5 click on the down triangle next to Select Media and scroll down to your ISO image which might be Ubuntu-Server (Virtual CD) and click Next.

![step 12](../images/idrac/idrac-install-step12.png)

Review the settings and click Finish.

![Step 13](../images/idrac/idrac-install-step13.png)

I have not found the need to press any keys at this point the system should reboot and launch the Linux installer by default.  

The rest of these steps are based on the Ubuntu 22.04 install steps. Some of the default Ubuntu ISO files search for a cloud init file on the initial boot and take up to 5 minutes to time out.  Building a custom ISO with cloud init disabled would remove this delay but it has not been done yet.

![step 14](../images/idrac/idrac-install-step14.png)

The interface is now a textual user interface so you will have to navigate with your arrow keys, space bar and enter key.  

Select your language of choice and press enter.

Select your keyboard of choice and press enter.

Select your type of Install and press enter.

![step 15](../images/idrac/idrac-install-step15.png)

Now we want to configure the management interface on the server.  This is en012399np0.  Select this interface press enter and navigate down to Edit IPv4. Press enter again to display the IPv4 Method options, use the arrow key to highlight Manual and Press enter.

![step 16](../images/idrac/idrac-install-step16.png)

Now enter your network settings. Be sure to set your management IP, it should be an even number from 32 to 42.

![step 17](../images/idrac/idrac-install-step17.png)

The rest of the steps should be self explanatory.  

Prior to starting the Reboot, disconnect the Virtual Media.  If you forget you can do this during the process as it will pause when the mapped drive is detected.

![reboot](../images/idrac/idrac-install-reboot.png)
Once complete reboot and login to your Titan server.


( Next: [Step 1 ](titan-on-hardware-step1.md))  
( Return: [Repo Landing Page](../README.md))  

___
End of Section 
___