#!/bin/bash

Primary_NTP_Server=$( grep server /etc/ntp.conf  | sed -n '$p' | awk '{print $2}' )

echo "Monitoring primary NTP server $Primary_NTP_Server"

while true 
do

    echo "--------------------------------------------------------------------------------"
    echo "Server stats as of $( date ) :"
    ntpq -c pe | grep $Primary_NTP_Server

    if ntpq -c pe | grep $Primary_NTP_Server  | grep '^*' > /dev/null 
    then
        echo "server $Primary_NTP_Server is running as expected"
    else
        echo "server $Primary_NTP_Server is not running correctly."
    fi 

    sleep 60
done
