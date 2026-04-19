🧠 CTF Challenge Questions

❓ MCQ Questions (Based on Challenge)

1. Where were the credentials initially hidden?
A. /etc/passwd
B. /.git/logs/HEAD
C. /var/log/auth.log
D. /home/devuser/.ssh/id_rsa
Answer: B

2. What encoding format was used to obfuscate the credentials?
A. Base64
B. MD5 hash
C. ASCII text encoded in hexadecimal
D. ROT13 cipher
Answer: C

3. Which command correctly decodes a hex-encoded string to ASCII?
A. echo "hex" | base64 -d
B. echo "hex" | xxd -r -p
C. echo "hex" | md5sum
D. echo "hex" | openssl enc -d -aes-256
Answer: B

4. What file confirmed the user was inside a container?
A. /proc/version
B. /.dockerenv
C. /etc/hostname
D. /run/container_type
Answer: B

5. What was the critical misconfiguration enabling container escape?
A. World-writable docker binary
B. Exposed Docker socket mounted inside container
C. SUID docker CLI
D. Weak SSH key permissions
Answer: B

6. Why doesn't `mount | grep sock` show the custom socket path?
A. Socket is encrypted
B. It's a symlink, not a filesystem mount
C. Docker hides it for security
D. Permission denied
Answer: B

7. Which group membership is required to access the Docker socket?
A. root
B. sudo
C. docker
D. admin
Answer: C

8. What command achieves host filesystem access from the container?
A. docker exec -it host bash
B. docker run -v /:/mnt --rm -it ubuntu chroot /mnt bash
C. nsenter --target 1 --mount --bash
D. runc exec --root /host
Answer: B

🏁 Final Flag Question

What is the correct flag?
A. `flag{git_leak_to_root}`
B. `flag{c0nt4in3r_3sc4p3_r0ot}`
C. `flag{hex_decode_escape}`
D. `flag{docker_socket_pwn}`
Answer: B

🎯 Summary

This challenge tested:
- Web application reconnaissance and hidden path discovery
- Git repository exposure analysis
- Hex-encoded credential recognition and decoding techniques
- Container environment detection (.dockerenv)
- Docker socket enumeration (symlink vs mount distinction)
- Docker group membership verification
- Host filesystem mounting via docker run -v
- chroot-based container escape methodology
- Professional documentation of multi-stage attack chains

📊 Difficulty Rating: Hard

🕐 Estimated Time: 45-90 minutes

🔑 Prerequisites:
- Basic web enumeration (ffuf/gobuster)
- Hex encoding/decoding knowledge
- SSH access fundamentals
- Docker container concepts
- Linux privilege escalation techniques