STOCKFARM PHOTO DEMO SETUP
Back up database and private storage. Requires admin-only stockfarm_db and Razorpay test mode.
Extract demo_setup into C:\xampp\htdocs\stockfarm_backend\ (replace old demo_setup files).
Start MySQL, open CMD and run:
cd /d C:\xampp\htdocs\stockfarm_backend\demo_setup
C:\xampp\php\php.exe seed.php --seed
Open credentials.csv in Excel. No gateway calls; simulated payments cannot be refunded via Razorpay. All photos are AI-generated fictional demo material. Coordinates approximate. Profile portraits are verification attachments. Extra photos are bundled but not all are used; no disaster evidence table. No deletion of existing physical files. Remove demo_setup from web root after use. PHP syntax checked; local DB execution not tested.
