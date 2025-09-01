#!/bin/bash
#===============================================================================
#
#          FILE:  zeorize_keys.bash
# 
#         USAGE:  ./zeorize_keys.bash 
# 
#   DESCRIPTION: accepts a file parameter. The file is made of lines containing file names to be shredded 
# 
#       OPTIONS:  ---
#  REQUIREMENTS:  ---
#          BUGS:  ---
#         NOTES:  ---
#        AUTHOR:   (Yosi Izaq), 
#       COMPANY:  
#       VERSION:  1.0
#       CREATED:  01/03/10 16:25:31 JST
#      REVISION:  ---
#===============================================================================


help ()
{
        echo "This script shreds all key material files as listed in the file that serves as it's only argument";
        echo "usage:";
        echo "zeorize_keys.bash <keys_file>"
        exit -1
}

ARGS=1

if [ $# -ne "$ARGS" ]
then 
        help
else
        echo "Key file list $1";
fi


Key_Files=$( cat $1 )

shred_files()
{
echo "Commencing Key Zeroization process"

args=( "$@" )

for file in ${args[@]}
do
        echo "Shredding key file $file"
        shred -z --remove $file
done
}

list_keys()
{
echo "listing keys"

args=( "$@" )

for file in ${args[@]}
do
        echo "listing key file $file"
        ls -l $file
done
}

verify_deletion()
{
echo "Verifying all keys were successfuly oblitirated"

args=( "$@" )

for file in ${args[@]}
do
        echo "Verifying key file $file was shredded successfuly"
        if [ -e $file ] 
        then
                echo "Error, file $file was not shredded"
        else
                echo "File $file has been successfuly shredded";
        fi
done
}

list_keys "${Key_Files[@]}"
shred_files "${Key_Files[@]}"
verify_deletion "${Key_Files[@]}"

