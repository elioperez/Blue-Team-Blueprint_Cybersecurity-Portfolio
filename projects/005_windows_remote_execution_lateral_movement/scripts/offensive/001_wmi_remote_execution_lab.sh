## Simulate remote execution from Kali.
# We will use Impacket's WMI execution client to run harmless commands on your own Windows 10 machine.

impacket-wmiexec './1@192.168.56.125'
