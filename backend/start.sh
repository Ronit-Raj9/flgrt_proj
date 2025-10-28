#\!/bin/bash

echo "🚀 Starting Flagright Backend..."
echo ""

# Wait for database to be ready
echo "⏳ Waiting for database connection..."
sleep 5

# Check if data already exists
echo "📊 Checking if database needs population..."
node -e "const {driver} = require('./config/database'); driver.session().run('MATCH (n) RETURN count(n) as count').then(result => { const count = result.records[0].get('count').toNumber(); console.log('Nodes in database:', count); if(count === 0) { console.log('Database is empty, will populate...'); process.exit(1); } else { console.log('Database already has data, skipping population'); process.exit(0); } }).catch(err => { console.error('Error:', err); process.exit(1); });"

if [ $? -eq 1 ]; then
  echo "📦 Populating database with sample data..."
  npm run populate
  echo "✅ Database populated successfully\!"
else
  echo "✅ Database already populated, skipping..."
fi

echo ""
echo "🚀 Starting server..."
node server.js
