#!/bin/bash
#===============================================================================
#
#          FILE:  zeorize_keys_machine.bash
# 
#         USAGE:  ./zeorize_keys_machine.bash 
# 
#   DESCRIPTION: securely wipe clean a machine 
# 
#       OPTIONS:  ---
#  REQUIREMENTS:  ---
#          BUGS:  ---
#         NOTES:  ---
#        AUTHOR:   (Yosi Izaq), 
#       COMPANY:  
#       VERSION:  1.0
#       CREATED:  Tue Feb  2 11:18:50 JST 2010
#      REVISION:  ---
#===============================================================================


#shut down the service
echo "Shutting down the service. Please wait."
/opt/app/bin/monit stop all

Progress="Progress: [----------------------------------------------------------------------------------------------------]"
SleepPeriod=10
#for iter in {1..$SleepPeriod}; do
for iter in $(seq 1 $SleepPeriod); do
	Progress=${Progress/-/=}
	echo "$Progress"
	#echo -n "."
	sleep 6
done

#FSTAB_FILE="fstab_dummy"
FSTAB_FILE="/etc/fstab"

#get list of partitions

#partitions=$( awk ' !/^#/ {print $2}' $FSTAB_FILE  )
#HardDisks=$( ls /dev/hd* )
HardDisks=( "/dev/smosvg/home" "/dev/smosvg/localdiskvol" "/dev/smosvg/optvol" "/dev/smosvg/recvol" "/dev/smosvg/storeddatavol" "/dev/smosvg/tmpvol" "/dev/smosvg/swapvol" )

# convert ext3 to 2
#Converting from Ext3 back to Ext2
#There may come a time when you want to convert back to Ext2. For directories other than the root directory or /usr, it's pretty easy. The following once again uses the example of /dev/hda10 mounted to directory /test:
#
#    * umount /dev/hda10
#    *     * tune2fs -O ^has_journal /dev/hda10
#    *         * e2fsck /dev/hda10
#    *             * Edit /etc/fstab to change /dev/hda10 to mount type ext2
#    *                 * mount /dev/hda10
#    *
#    *
#

for hd in ${HardDisks[@]}
do 
	echo "Performing secure deletion of hd $hd"
#	#turn off ext3 if needed
	if grep $hd $FSTAB_FILE | grep ext3 > /dev/null
	then
		echo "prtition $hd has journaling. Disabling now."
		# Do lazy unmount to avoid the notorious device is busy
		umount -l $hd
		tune2fs -O ^has_journal $hd
		e2fsck $hd
		#/ in pattern is problematic for sed, preceed with \
		hd_delim=${hd//\//\\/}
		#echo "exec: sed -i '/$hd_delim/s/ext3/ext2/' $FSTAB_FILE "
		#You will also need to amend /etc/fstab (as root) in your favourite text editor to change the entry to ext2. 
		#make sure to change in fstab to ext2
		echo "updated FSTAB entry to:"
		sed -i "/$hd_delim/s/ext3/ext2/" $FSTAB_FILE
		grep $hd /etc/fstab
	fi
	#
	shred -vz -n 2 $hd

	#add 10% 
	for i in $(seq 1 10) ; do
		Progress=${Progress/-/=}
	done
	echo "$Progress"

	#Once you have used the shred command you need to re-convert the file system back to ext3:
	#tune2fs -j $hd

	
done

#complete progress
Progress=${Progress//-/=}
echo "$Progress"
echo "Machine zeroization complete. Rebooting machine."
shutdown -r now
