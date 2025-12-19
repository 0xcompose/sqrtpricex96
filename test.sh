echo "Test 1 - Small number:"
./sqrtpricex96.sh 17715955711429571029610171616

echo -e "\nTest 2 - Large number (ETH:DAI):"
./sqrtpricex96.sh 4552234755200983230583166215033

echo -e "\nTest 3 - With symbols:"
./sqrtpricex96.sh -s0 DAI -s1 ETH 4552234755200983230583166215033

echo -e "\nTest 4 - Different decimals and inverted:"
./sqrtpricex96.sh -d0 6 -d1 18 -i -s0 USDC -s1 ETH 1506673274302120988651364689808458

echo -e "\nTest 5 - Custom precision:"
./sqrtpricex96.sh -p 4 4552234755200983230583166215033
