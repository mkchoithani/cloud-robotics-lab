from setuptools import setup
package_name = 'lab_basics_py'
setup(
    name=package_name, version='0.1.0', packages=[package_name],
    data_files=[('share/ament_index/resource_index/packages', ['resource/' + package_name]),
                ('share/' + package_name, ['package.xml'])],
    install_requires=['setuptools'], zip_safe=True,
    maintainer='robotics-lab', maintainer_email='robotics-lab@example.com',
    description='Minimal Python ROS 2 examples', license='Apache-2.0',
    entry_points={'console_scripts': [
        'talker = lab_basics_py.talker:main',
        'listener = lab_basics_py.listener:main',
    ]},
)
