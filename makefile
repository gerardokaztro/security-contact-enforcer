.PHONY: build deploy update

build:
	pip3 install -r requirements.txt -t src/package
	cp src/security_contact_enforcer.py src/package/

deploy: build
	cd infra && terraform apply

update:
	cp src/security_contact_enforcer.py src/package/
	rm -f src/security_contact_enforcer.zip
	cd src/package && zip -r ../security_contact_enforcer.zip .
	aws lambda update-function-code \
		--function-name security-contact-enforcer \
		--zip-file fileb://src/security_contact_enforcer.zip \
		--profile katalyzt-sandbox-admin \
		--region us-west-2